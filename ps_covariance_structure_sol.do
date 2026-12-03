*==================================================================
* Econ 628 -- The Covariance Structure of Log Wages
* Solution code
*
* Data: balanced Veneto panel, 1997-2001, 25% sample of workers
*       (166,939 workers x 5 years = 834,695 person-years)
*==================================================================
clear all
set more off
set seed 628
set matsize 800

local data "data/veneto_panel.csv"
local T = 5

import delimited "`data'", clear
xtset id year
xtdescribe
summarize
*==================================================================
* PART 0 -- residual wages
*
* Regress log daily wages on a gender dummy and a cubic in age,
* SEPARATELY BY YEAR.  Running it year by year also absorbs the year
* effects gamma_t, so the residual r_it has mean zero within each year.
*==================================================================
gen double r = .
forvalues t = 1997/2001 {
    qui reg log_dailywages female c.age##c.age##c.age if year==`t'
    qui predict double rh if e(sample), resid
    qui replace r = rh if year==`t'
    qui drop rh
    di "year `t': R2 = " %6.4f e(r2) "   N = " e(N)
}
label variable r "Residual log daily wage"
*==================================================================
* PART 1 -- the covariance structure and stationarity
*==================================================================
*--- (a) Sigma of the RESIDUALS -------------------------------------
keep id year r female
reshape wide r, i(id) j(year)
forvalues t = 1997/2001 {
    rename r`t' r`=`t'-1996'
}

rename female fem

correlate r1-r5, covariance
matrix Sigma = r(C)
di _n "{hline 64}" _n "Sigma (5 x 5), residual log daily wages" _n "{hline 64}"
matrix list Sigma, format(%9.5f)

*--- (c) Sigma read band by band -------------------------------------
* Under covariance stationarity every band of Sigma is constant.
di _n "{hline 64}" _n "(c) Sigma read band by band" _n "{hline 64}"
di "variances (the diagonal), 1997 -> 2001:"
di "   " %8.5f Sigma[1,1] "  " %8.5f Sigma[2,2] "  " %8.5f Sigma[3,3] ///
   "  " %8.5f Sigma[4,4] "  " %8.5f Sigma[5,5]
di "lag-1 covariances:"
di "   " %8.5f Sigma[2,1] "  " %8.5f Sigma[3,2] "  " %8.5f Sigma[4,3] ///
   "  " %8.5f Sigma[5,4]
di "lag-2 covariances:"
di "   " %8.5f Sigma[3,1] "  " %8.5f Sigma[4,2] "  " %8.5f Sigma[5,3]
di "lag-3 covariances:"
di "   " %8.5f Sigma[4,1] "  " %8.5f Sigma[5,2]
di "lag-4 covariance:"
di "   " %8.5f Sigma[5,1]




*==================================================================
*construct the ACF
scalar gg0 = (Sigma[1,1]+Sigma[2,2]+Sigma[3,3]+Sigma[4,4]+Sigma[5,5])/5
scalar gg1 = (Sigma[2,1]+Sigma[3,2]+Sigma[4,3]+Sigma[5,4])/4
scalar gg2 = (Sigma[3,1]+Sigma[4,2]+Sigma[5,3])/3
scalar gg3 = (Sigma[4,1]+Sigma[5,2])/2
scalar gg4 =  Sigma[5,1]

*------------------------------------------------------------------
* The sample ACF, and the two models calibrated to it
*
*   rhohat(k) = gammahat(k)/gammahat(0)
*
*   Model FE : rho(k) = lambda, FLAT.      Calibrate lambda = rhohat(1).
*   Model AR : rho(k) = phi^k, GEOMETRIC.  Calibrate phi    = rhohat(1).
*
* Both then reproduce rho(0)=1 and rhohat(1) EXACTLY, so lag one carries
* no information with which to tell them apart: with T=2 the question
* cannot be answered.  Everything at k >= 2 is informative.
*------------------------------------------------------------------
scalar rho1hat = gg1/gg0

di _n "{hline 64}"
di "calibration: lambda = phi = rhohat(1) = " %9.5f rho1hat
di "{hline 64}"

preserve
clear
set obs 5
gen k = _n - 1

* the sample ACF
gen double actual = .
forvalues j = 1/5 {
    local kk = `j' - 1
    qui replace actual = gg`kk'/gg0 in `j'
}

* the two calibrated models
gen double fe  = cond(k==0, 1, rho1hat)      // flat at lambda
gen double ar1 = rho1hat^k                   // geometric, phi^k

di _n "{hline 78}"
di "   k        FE        AR(1)      data     data-AR(1)    FE-data"
di "{hline 78}"
forvalues j = 1/5 {
    di %4.0f k[`j'] "  " %9.5f fe[`j'] "  " %9.5f ar1[`j'] "  " %9.5f actual[`j'] ///
       "  " %9.5f actual[`j']-ar1[`j'] "  " %9.5f fe[`j']-actual[`j']
}
di "{hline 78}"
di "k=0 and k=1 agree by construction; everything at k>=2 is informative."

scalar fe4 = fe[5]
scalar ar4 = ar1[5]
scalar da4 = actual[5]

export delimited k actual fe ar1 using "aux/acf_numbers.csv", replace

*--- the picture ---------------------------------------------------
twoway ///
  (line   fe     k, lcolor("244 114 48")  lwidth(medthick) lpattern(dash))        ///
  (line   ar1    k, lcolor("0 184 148")   lwidth(medthick) lpattern(shortdash))   ///
  (connected actual k, lcolor("37 125 224") lwidth(medthick)                      ///
                       mcolor("37 125 224") msymbol(O) msize(medlarge))           ///
  , ///
  ytitle("autocorrelation {&rho}(k)") xtitle("lag k (years)")                     ///
  xlabel(0(1)4, grid glwidth(vthin) glcolor(gs14))                                ///
  ylabel(0.7(0.05)1.0, angle(0) format(%4.2f) grid glwidth(vthin) glcolor(gs14))  ///
  title("Person effects or genuine dynamics?", size(medium))                      ///
  subtitle("both models calibrated to the sample {&rho}(1)", size(small))         ///
  text(`=scalar(fe4)' 3.90 "Model FE", color("244 114 48") size(small) place(nw)) ///
  text(`=scalar(da4)' 3.85 "Data",     color("37 125 224") size(small) place(sw)) ///
  text(`=scalar(ar4)' 3.90 "Model AR", color("0 184 148")  size(small) place(sw)) ///
  legend(order(3 "Data" 1 "Model FE: flat at {&lambda}"                           ///
               2 "Model AR: {&phi}{sup:k}")                                       ///
         rows(1) size(small) position(6) region(lstyle(none)))                    ///
  graphregion(color(white)) plotregion(color(white) margin(medium))
graph export "aux/acf_fe_vs_ar1_stata.pdf", replace
graph export "aux/acf_fe_vs_ar1_stata.png", replace width(1600)
restore

di _n "{hline 72}"
di "CONCLUSION.  At k = 4 the data sit at " %6.4f da4 ", Model FE predicts " %6.4f fe4
di "  and Model AR predicts " %6.4f ar4 ".  Model FE errs UPWARD by " %6.4f (fe4-da4)
di "  (it makes persistence permanent, so the ACF never decays); Model AR"
di "  errs DOWNWARD by " %6.4f (da4-ar4) " (it makes every shock temporary, so the"
di "  ACF decays too fast).  The data lie strictly between the two at every"
di "  k >= 2: neither is adequate, which is what motivates Part 3."
di "{hline 72}"
stop
*==================================================================
* PART 3 -- minimum distance estimation of the full model
*
* (a) THE MAPPING theta -> Sigma.
*
*   r_it = alpha_i + v_it,   v_it = phi v_i,t-1 + eps_it,  |phi| < 1,
*   v_i1 drawn from its stationary distribution, alpha_i independent
*   of every eps_is.  Write s2v = Var(v_it).
*
*   Stationarity of v pins down its variance:
*       s2v = phi^2 s2v + s2e      =>      s2v = s2e/(1-phi^2).
*   Iterating the recursion k steps,
*       v_it = phi^k v_i,t-k + sum_{j=0}^{k-1} phi^j eps_i,t-j,
*   and every eps_i,t-j with j < k is uncorrelated with v_i,t-k, so
*       Cov(v_it, v_is) = phi^|t-s| s2v.
*   alpha_i is constant over t and independent of the eps, hence
*
*       f_ts(theta) = Sigma_ts(theta) = s2a + phi^|t-s| s2v.
*
*   theta = (s2a, s2v, phi)'.
*     moments    : T(T+1)/2 = 15   (Sigma is symmetric)
*     parameters : 3
*     overidentifying restrictions: 15 - 3 = 12
*
*   Nesting:  phi = 0 gives Model FE (rho flat at lambda);
*             s2a = 0 gives Model AR (rho = phi^k).
*
* (b) WHERE THE 12 RESTRICTIONS COME FROM.
*
*   f_ts depends on (t,s) only through |t-s|, so the 15 fitted moments
*   take only 5 distinct values.  Collapsing 15 free moments onto 5
*   bands is exactly the 10 restrictions of part (1c) -- 4 along the
*   diagonal, then 3, 2 and 1 along the off-diagonal bands.
*
*   That leaves the 5 band averages gamma(0),...,gamma(4) to be
*   described by 3 parameters, i.e. 2 further restrictions, this time
*   on the SHAPE of the autocovariance function:
*       gamma(k) - s2a = phi^k (gamma(0) - s2a),   k = 1,...,4,
*   i.e. once the permanent part is taken out, what is left must decay
*   at a constant geometric rate.  10 + 2 = 12.
*
*   What to expect: part (1c) found Sigma to be Toeplitz, and part (2e)
*   found an ACF that is neither flat (Model FE) nor a pure geometric
*   (Model AR) but sits between them -- which is exactly the shape
*   lambda + (1-lambda) phi^k.  So we expect the test to PASS.
*==================================================================

*--- the 15 sample moments and their covariance matrix ----------------
* Each Sigma_ts is the sample MEAN of the products r_it * r_is, so
* pi = vech(Sigmahat) is a vector of 15 sample means.  The CLT applies
* to it directly, and -mean- returns Vhat/N: the piece we need both for
* the efficient weight matrix and for the standard errors.
* (r_it already has mean zero within each year, so no re-centering.)
forvalues t = 1/5 {
    forvalues s = `t'/5 {
        qui gen double p`t'`s' = r`t'*r`s'
    }
}
* order: the five variances, then the lag-1 band, lag-2, lag-3, lag-4
mean p11 p22 p33 p44 p55  p12 p23 p34 p45  p13 p24 p35  p14 p25  p15
estimates store MOMENTS
matrix b_s = e(b)
matrix V_s = e(V)          // this is Vhat/N
scalar NN  = e(N)

*--- export the moments and their covariance matrix, for MATLAB -------
* aux/md_pi.csv : t, s, lag, pi   -- the 15 elements of vech(Sigmahat),
*                                    in the order they enter -mean- above
* aux/md_V.csv  : the 15 x 15 estimated Var(pi) = Vhat/N, no header
*
* Vhat/N is all MATLAB needs: the N cancels out of both the standard
* errors and the overidentification statistic, so no scalar is exported.
preserve
    clear
    set obs 15
    svmat double V_s
    export delimited using "aux/md_V.csv", replace novarnames
restore

preserve
    clear
    set obs 15
    gen int    t   = .
    gen int    s   = .
    gen int    lag = .
    gen double pi  = .
    local j = 0
    forvalues k = 0/4 {
        local up = 5 - `k'
        forvalues tt = 1/`up' {
            local ++j
            local ss = `tt' + `k'
            qui replace t   = `tt'        in `j'
            qui replace s   = `ss'        in `j'
            qui replace lag = `k'         in `j'
            qui replace pi  = b_s[1,`j']  in `j'
        }
    }
    export delimited using "aux/md_pi.csv", replace
    list, noobs sep(5)
restore

di _n "=== wrote aux/md_pi.csv and aux/md_V.csv; now run md_veneto.m ==="
exit
