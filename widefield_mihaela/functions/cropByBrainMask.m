function overallBBox = cropByBrainMask(mask)
    [labels, ~] = bwlabel(mask);
    props = regionprops(labels, 'BoundingBox');
    allBBoxes = cat(1, props.BoundingBox);
    minX = min(allBBoxes(:,1));
    minY = min(allBBoxes(:,2));
    maxX = max(allBBoxes(:,1) + allBBoxes(:,3));
    maxY = max(allBBoxes(:,2) + allBBoxes(:,4));
    overallBBox = [minX, minY, maxX - minX, maxY - minY];
    % croppedImage = imcrop(image, overallBBox);
end