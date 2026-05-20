function [roi_mean, roi_sem] = calculateROIstats(opts, ROI_inds, condition_dff)
    roi_mean = zeros(1, length(ROI_inds));
    roi_sem = zeros(1, length(ROI_inds));
    for roi_i = 1:length(ROI_inds)
        roi_condition1_dff = squeeze(condition_dff(:, ROI_inds(roi_i), :));
        roi_condition1_dff = roi_condition1_dff(:, round(opts.preStim*opts.fps:(opts.preStim*opts.fps + opts.stimDur*opts.fps)-1)); % stim period
        roi_max = max(roi_condition1_dff, [], 2);
        roi_time = zeros(1, size(roi_condition1_dff, 1));
        for t = 1:size(roi_condition1_dff, 1)
            tt = squeeze(roi_condition1_dff(t, :));
            try
                roi_time(t) = min(find(tt==roi_max(t)))/opts.fps;
            catch
                disp('debug point');
            end
        end
        roi_mean(roi_i) = mean(roi_time);
        roi_sem(roi_i) = std(roi_time)/sqrt(length(roi_time));
    end
end