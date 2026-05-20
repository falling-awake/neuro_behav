function plotMontageTrialType(dFF, opts, plotTitle)
    if size(dFF, 1)== 512 && size(dFF, 2)==512
        brain_outlined = zeros(size(dFF));
        for t = 1:size(dFF, 3)
            brain_outlined(:,:,t) = rot90(squeeze(dFF(:,:,t)).*opts.outline_map, -1);
        end
        mask = rot90(opts.outline, -1);
        rectout = cropByBrainMask(mask);
        sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
        sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
        sizeZ = size(dFF, 3);
        cropped = zeros([sizeX, sizeY, sizeZ]);
        for i = 1:sizeZ
            cropped(:,:,i) = brain_outlined(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
        end
    else
        rectout = cropByBrainMask(opts.outline);
        mask = opts.outline_map;
        mask = mask(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        cropped = zeros(size(dFF, 2), size(dFF, 1), size(dFF, 3));
        for i =1:size(dFF, 3)
            cropped(:, :, i) = rot90(squeeze(dFF(:,:,i)).*mask, -1);
        end
    end
    figure
    nCols = opts.fps;
    nRows = ceil(size(dFF,3)/opts.fps);
    montage(cropped, 'Size', [nRows, nCols])
    map = colormap_BlueWhiteRed();
    colormap(map);
    colorbar
    set(gca, 'clim', [-prctile(cropped(:), 98) prctile(cropped(:), 98)]);
    h = gca;
    aspectRatio = size(cropped,2)/size(cropped,1);
    
%     nCols = ceil(sqrt(size(cropped,3)*1/aspectRatio));
%     nRows = ceil(sqrt(size(cropped,3)*aspectRatio));
    if rem(opts.stimStartFrame, nCols)>0
        rowPos = fix(opts.stimStartFrame / nCols)+1;
    else
        rowPos = fix(opts.stimStartFrame / nCols);
    end
    colPos = mod(opts.stimStartFrame - 1, nCols) + 1;

    rectX = (h.XLim(2)/nCols)*(colPos-1);
    rectY = (h.YLim(2)/nRows)*(rowPos-1);

    rectWidth = (h.XLim(2)/(nCols*aspectRatio)); %actually height
    rectHeight = (h.YLim(2)/nCols);
    % Draw the rectangle
    hold on;
    rectangle('Position', [rectX, rectY, rectHeight, rectWidth], 'EdgeColor', 'k', 'LineWidth', 2);
    hold off;
    title(sprintf('%s, Sampling rate = %d Hz', plotTitle, round(opts.fps)))
end

