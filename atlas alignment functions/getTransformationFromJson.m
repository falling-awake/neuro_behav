function outputImage = getTransformationFromJson(alignment, maskall, reference)
% Not working. Idea is to read transformation parameters from json and
% produce the transofrmation matrix based on these parameters. 
    tform = affine2d([alignment.fitpars.scale * cosd(-alignment.fitpars.rotation), -sind(-alignment.fitpars.rotation), 0; ...
                      sind(-alignment.fitpars.rotation), alignment.fitpars.scale * cosd(-alignment.fitpars.rotation), 0; ...
                      alignment.fitpars.translation(1), alignment.fitpars.translation(2), 1]);
    outputImage = imwarp(maskall, tform, 'OutputView', imref2d(size(reference)));
end