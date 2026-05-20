function ROI_mat = getROIMatFrom2DStackContinuous(matfile_path, opts)
    data = load(matfile_path);
    image_height = data.image_height;
    image_width = data.image_width;
    registered = imcrop(opts.atlasRegistered, opts.rectout);
    [n_pixels, n_timepoints] = size(data, 'dFF');
    if n_pixels ~= image_height * image_width
        error('dFF size does not match expected image dimensions');
    end
    n_regions = length(opts.region_acronyms);
    ROI_mat = zeros(n_regions, n_timepoints, 'single');
    for region_i = 1:n_regions
        ROI = opts.region_acronyms{region_i};
        tol = 1e-4; 
        region_val = (find(strcmp(opts.region_acronyms, ROI)) * 10000) / 10000;
        mask = abs(registered - region_val) < tol;
        mask = reshape(logical(mask), image_height*image_width, 1);
        if sum(mask) == 0
            ROI_mat(region_i, :) = NaN;
            continue;
        end
        inds = find(mask);
        region_dFF = data.dFF(inds, :);
%         for i = 1:length(inds)
%             region_dFF(i, :) = data.dFF(inds(i), :);  % valid matfile access
%         end
        ROI_mat(region_i, :) = mean(region_dFF, 1, 'omitnan');
    end
end
