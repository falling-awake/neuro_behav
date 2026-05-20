function [dFF, dFF_zscored, dFF_pca] = calculateDFF(trialMat, baseline_range, opts, subtract, average, zscore, doPca)
    % trialMat - 4D matrix: trials x time x images
    % baseline_range - [start end] in minutes relative to stimulus onset
    % (0)
    % subtract - if 1 - do baseline subtraction before dFF calculation
    % average - if true, averages across trials and returns z-scored trial
    % progression (autocropped to brain mask)
    dFF = zeros(size(trialMat));
    n = size(dFF, 1);
    baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
    for k = 1:n
        trial = squeeze(trialMat(k,:,:,:));
        trial = double(trial);
        if subtract == true
            try
                trial = bsxfun(@minus, trial, mean(opts.p1));
            catch
                opts.p1 = calculatePercentile(opts, 1);
                trial = bsxfun(@minus, trial, mean(opts.p1));
            end
        end
        baseline = nanmean(trial(baseline_inds(1)+1:baseline_inds(2), :,:));
        trial = bsxfun(@minus, trial, baseline);
        trial = bsxfun(@rdivide, trial, baseline);
        dFF(k, :,:,:) = trial;
    end
    if average == true
%         dFF = squeeze(nanmean(dFF, 1));
%         dFF = permute(dFF, [2,3,1]);
        if strcmp(zscore, 'z-score')
            dFF = squeeze(nanmean(dFF, 1));
            dFF = permute(dFF, [2,3,1]);
            if nargout>1
                dFF_zscored = zscoredFFTrialType(dFF);
            end
        elseif strcmp(zscore, 'own')
            % place for own function
            if (isfield(opts, 'mean_image') && isfield(opts, 'std_image'))
                if opts.crop == true
                    rectout = cropByBrainMask(opts.outline);
                    dFF_cropped = zeros(size(dFF, 1), size(dFF, 2), round(rectout(4))+1, round(rectout(3))+1);
                    for trial_i = 1:size(dFF, 1)
                        for time_i = 1:size(dFF, 2)
                            dFF_cropped(trial_i, time_i, :, :) = dFF(trial_i, time_i, round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
                            dFF_cropped(trial_i, time_i, :, :) = squeeze(dFF_cropped(trial_i, time_i, :, :)) - opts.mean_image;
                            dFF_cropped(trial_i, time_i, :, :) = squeeze(dFF_cropped(trial_i, time_i, :, :))./opts.std_image;
                        end
                    end
                    if nargout> 1
                        dFF_zscored = squeeze(nanmean(dFF_cropped, 1));
                        dFF_zscored = permute(dFF_zscored, [2,3,1]);
                    end
                else
                    if nargout > 1
                        dFF_zscored = zeros(size(dFF));
                        for trial_i = 1:size(dFF, 1)
                          for time_i = 1:size(dFF, 2)
                              dFF_zscored(trial_i, time_i, :, :) = squeeze(dFF(trial_i, time_i, :, :)) - opts.mean_image;
                              dFF_zscored(trial_i, time_i, :, :) = squeeze(dFF(trial_i, time_i, :, :))./opts.std_image;
                          end
                        end
                        dFF = squeeze(nanmean(dFF, 1));
                        dFF = permute(dFF, [2, 3, 1]);
                    end
                end
                
            else
                error('No estimates of mean and std found. Cannot perform own z-scoring');
            end
        elseif strcmp(zscore, 'none')
            dFF = squeeze(nanmean(dFF, 1));
            dFF = permute(dFF, [2,3,1]);
            if nargout > 1
                dFF_zscored = dFF;
            end
        end
        if doPca == true
            [width, height, n_frames] = size(dFF_zscored);
            [coeff, score, latent, tsquared, explained, mu] = pca(reshape(dFF_zscored, width*height, n_frames));
            comp = score(:, 1:10) * coeff(:, 1:10)';
            comp = bsxfun(@plus, comp, mu);
            if nargout>2
                dFF_pca = reshape(comp, width, height, []);
            end
        end
    end
end