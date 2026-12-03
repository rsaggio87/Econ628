%% read inputs
clc
clear
M    = readmatrix(fullfile('aux','md_pi.csv'), 'NumHeaderLines', 1);
V    = readmatrix(fullfile('aux','md_V.csv'));
%% find theta with W = I
opt  = optimset('TolX',1e-10,'TolFun',1e-10,'MaxFunEvals',1e4,'MaxIter',1e4);
th_I = fminsearch(@(th) md_veneto_fun(th,M,eye(15)), [0.1;0.03;0.5], opt);

%% find theta with optimal weighting matrix W = V^-1.
Wopt = inv(V);
th_V = fminsearch(@(th) md_veneto_fun(th,M,Wopt), th_I, opt);

%% print answers.
lag = M(:,3);  pih = M(:,4);  n = numel(pih);  df = n-3;
for j = 1:2
    if j==1, nm='W = I'; th=th_I; W=eye(n); else, nm='W = V^-1'; th=th_V; W=Wopt; end
    d  = pih - (th(1) + th(2)*th(3).^lag);
    G  = [ones(n,1), th(3).^lag, lag.*th(3).^max(lag-1,0)*th(2)];  G(lag==0,3) = 0;
    A  = (G'*W*G)\eye(3);
    Vt = A*(G'*W*V*W*G)*A;                       % N cancels: V is Var(pi)
    P  = eye(n) - G*A*G'*W;
    J  = d'*pinv(P*V*P')*d;                      % overid, rank df
    g  = [th(2); -th(1); 0]/(th(1)+th(2))^2;     % delta method for lambda
    fprintf('\n%s\n', nm);
    fprintf('  sigma^2_alpha %9.5f  (%7.5f)\n', th(1), sqrt(Vt(1,1)));
    fprintf('  sigma^2_v     %9.5f  (%7.5f)\n', th(2), sqrt(Vt(2,2)));
    fprintf('  phi           %9.5f  (%7.5f)\n', th(3), sqrt(Vt(3,3)));
    fprintf('  lambda        %9.5f  (%7.5f)\n', th(1)/(th(1)+th(2)), sqrt(g'*Vt*g));
    fprintf('  chi2_%d       %9.3f   p = %.4f\n', df, J, gammainc(J/2,df/2,'upper'));
    fprintf('  R2 over %d moments %7.4f   max|resid| %8.5f\n', ...
            n, 1-(d'*d)/sum((pih-mean(pih)).^2), max(abs(d)));
end


