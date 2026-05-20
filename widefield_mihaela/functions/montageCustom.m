function imagesToDisplay = montageCustom(opts, dFF, range, step)
    dFF_mean = squeeze(nanmean(dFF, 1));
    dFF_mean = permute(dFF_mean, [2,3,1]);
    timepoints = range(1):step:range(2);
    imagesToDisplay = zeros([size(dFF_mean, 1), size(dFF_mean, 2), length(timepoints)]);
    for i = 1:length(timepoints)
        imagesToDisplay(:,:,i) = rot90(dFF_mean(:,:,round(opts.preStim*opts.fps + opts.fps*timepoints(i))).*opts.outline.*opts.outline_map,-1);
    end