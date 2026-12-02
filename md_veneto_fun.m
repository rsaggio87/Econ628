function fit = md_veneto_fun(theta,M,V)
pi = M(:,4);
f_theta = theta(1) + theta(2) * theta(3).^M(:,3);   % s2a + s2v*phi^|t-s|
fit = (pi-f_theta)'*V*(pi-f_theta);
end