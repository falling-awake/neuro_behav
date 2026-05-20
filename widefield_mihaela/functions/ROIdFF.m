function ROI_trials = ROIdFF(opts, ROI, dFF)
    % This function plots average dFF across trials for region ROI and shades with SEM
    % ROI - cortical area acronym as used in Allen Atlas
    % dFF - 4D matrix: trials x time points x image size(1) x image size(2)
    tmp = zeros(size(dFF,1), size(dFF, 2));
    if isfield(opts, 'registered')
        registered = round(opts.registered, 4);
        mask = (registered == (find(strcmp(opts.region_acronyms, ROI))*10000)/10000);
        for trial_i = 1:size(dFF, 1)
            for time_j = 1:size(dFF, 2)
                frame = squeeze(dFF(trial_i, time_j, :, :));
                tmp(trial_i, time_j) = nanmean(nonzeros(frame.*mask));
            end
        end
    ROI_trials = tmp;
    end
end