function s = matched_filter(R, t, nClusters, reflFloor)
%MATCHED_FILTER Clustered matched filter in log-reflectance space.
%
%   s = matched_filter(R, t, nClusters, reflFloor)
%
%   R          bands x pixels reflectance or radiance ratio
%   t          bands x 1 target: change in log-reflectance per unit strength
%              (negative in the absorption window, zero elsewhere; see co2_target)
%   nClusters  number of k-means clusters used for the local noise covariance
%              (1 gives the standard global matched filter)
%   reflFloor  pixels with any value at or below this are excluded
%
%   s          1 x pixels score. 0 = background, 1 = target strength.
%
%   Deviations are measured from the scene-wide background mean, not from
%   each cluster's mean. Subtracting the cluster mean removes any signal
%   that forms a cluster of its own, which drives the score toward zero.

[nb, nP] = size(R);
t = t(:);

valid = all(isfinite(R), 1) & all(R > reflFloor, 1);

% Per-pixel brightness normalisation using bands outside the absorption window.
% Removes broadband brightness (aerosol, surface) without touching the absorption.
nonAbs = (t == 0);
R = R ./ mean(R(nonAbs, :), 1);

Xt = log(R(:, valid))';                    % valid pixels x bands
mu = mean(Xt, 1);                          % scene-wide background mean

if nClusters == 1
    lab = ones(size(Xt, 1), 1);
else
    lab = kmeans(Xt, nClusters, 'Replicates', 3, 'Display', 'off');
end

sv = nan(size(Xt, 1), 1);
for k = 1:max(lab)
    idx = lab == k;
    if nnz(idx) < nb + 2
        continue                            % too few pixels for a stable covariance
    end
    Z  = Xt(idx, :);
    Zc = Z - mean(Z, 1);                    % local noise around the cluster
    C  = (Zc' * Zc) / (size(Zc, 1) - 1);
    C  = C + 1e-6 * mean(diag(C)) * eye(nb);
    w  = C \ t;
    sv(idx) = ((Z - mu) * w) / (t' * w);    % score against the global background
end

s = nan(1, nP);
s(valid) = sv';
end