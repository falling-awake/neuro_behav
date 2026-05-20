function imagesToDisplay = montageCustom3(opts, dFF, range, step)
%     dFF_mean = squeeze(nanmean(dFF, 1));
%     dFF_mean = permute(dFF, [2,3,1]);
    timepoints = range(1):step:range(2);
    if size(dFF, 1) == 512 && size(dFF, 2) == 512
        imagesToDisplay = zeros([size(dFF, 1), size(dFF, 2), length(timepoints)]);
        for i = 1:length(timepoints)
            imagesToDisplay(:,:,i) = rot90(dFF(:,:,round(opts.preStim*opts.fps + opts.fps*timepoints(i))).*opts.outline.*opts.outline_map,-1);
        end
    else
        rectout = cropByBrainMask(opts.outline);
        outline = opts.outline;
        outline = outline(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        mask = opts.outline_map;
        mask = mask(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        imagesToDisplay = zeros(size(dFF, 2), size(dFF, 1), length(timepoints));
        for i =1:length(timepoints)
            imagesToDisplay(:, :, i) = rot90(squeeze(dFF(:,:,round(opts.preStim*opts.fps + opts.fps*timepoints(i)))).*outline.*mask, -1);
        end
        
    end
end
