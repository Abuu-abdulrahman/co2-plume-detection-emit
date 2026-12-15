function [slope, intercept, rec] = injection_test(R, wl, A, Lp, Hp, hot, levels, method)
%INJECTION_TEST Recovery of known absorption injected into plume pixels.
%
%   [slope, intercept, rec] = injection_test(R, wl, A, Lp, Hp, hot, levels, method)
%
%   R       bands x pixels radiance or reflectance
%   hot     logical mask of plume pixels (any orientation)
%   levels  injected fractional absorptions, e.g. [0 0.01 0.02 0.03 0.05]
%   method  function handle @(X, wl, A, Lp, Hp) returning 1 x pixels band depth
%
%   rec(i)  mean depth inside minus outside the mask at injection level i
%   slope   1.00 means full recovery; intercept is the no-injection baseline

hotV = hot(:)';
rec  = zeros(size(levels));
for i = 1:numel(levels)
    Ri = R;
    Ri(A, hotV) = Ri(A, hotV) * (1 - levels(i));
    d = method(Ri, wl, A, Lp, Hp);
    rec(i) = mean(d(hotV), 'omitnan') - mean(d(~hotV), 'omitnan');
end
p = polyfit(levels, rec, 1);
slope = p(1);
intercept = p(2);
end