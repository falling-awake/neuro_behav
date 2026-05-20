function ROI_mat = getROIMatFrom2DStack(stack, opts)
    if isfield(opts, 'atlasRegistered')
        registered = imcrop(opts.atlasRegistered, opts.rectout);
        registered = round(registered,4);
        image_height = size(registered,1);
        image_width = size(registered,2);
    else
        registered = imcrop(opts.registered, opts.rectout);
        registered = round(registered,4);
        image_height = size(registered, 1);
        image_width = size(registered,2);
    end
    min_n_frames = min(cellfun(@(x) numel(x), opts.stack_idx));
    if isfield(opts, 'downsample')
        if opts.downsample
            for i = 1:length(opts.stack_idx)
                temp = opts.stack_idx{i};
                temp = floor(temp/2);
                temp = unique(temp);
                opts.stack_idx{i} = temp;
            end
            min_n_frames = min(cellfun(@(x) numel(x), opts.stack_idx));
        end
    end
    ROI_mat = zeros(length(opts.stack_idx), length(opts.region_acronyms), min_n_frames, 'single');
    for trial_i = 1:length(opts.stack_idx)
        idx = opts.stack_idx{trial_i}+1;
        idx = idx(1:min_n_frames);
        try
            if idx(end) > size(stack.Data.frames, 2)
                continue
            end
            trial = stack.Data.frames(:,idx);
        catch 
            if idx(end) > size(stack.dFF, 2)
                continue
            end
            trial = stack.dFF(:,idx);
        end
        for region_i = 1:length(opts.region_acronyms)
            ROI = opts.region_acronyms{region_i};
            mask = (registered == (find(strcmp(opts.region_acronyms, ROI))*10000)/10000);
            mask = reshape(logical(mask), image_height*image_width, 1);
%             roi_trial = trial.*mask
            ROI_mat(trial_i, region_i, :) = mean(trial(mask, :), 1, 'omitnan');

%             roi_trial(roi_trial==0) = nan; % becaus of point-wise multiplication, points outside my mask are 0.
%             ROI_mat(trial_i, region_i, :) = squeeze(nanmean(roi_trial, [1 2]));
        end
    end    
end