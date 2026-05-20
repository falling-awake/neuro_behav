function [tform]= register2images(referenceI, movingI,plotIt)


%% Align the moving image with the fixed image
%   movingRegistered = imregister(moving, fixed, 'affine', optimizer, metric);
%
%   % View registered images
%   figure
%   imshowpair(fixed, movingRegistered,'Scaling','joint');
[optimizer, metric] = imregconfig('multimodal');
registeredI=imregister(movingI,referenceI, 'similarity', optimizer, metric);
tform=imregtform(movingI,referenceI, 'similarity', optimizer, metric);
registeredI = imwarp(movingI,tform,'OutputView',imref2d(size(referenceI)));

if plotIt
    figure;
    subplot(2,2,1)
    imagesc(movingI);
    colormap(gray); axis equal; box off
        
    subplot(2,2,2)
    imagesc(referenceI);
    colormap(gray); axis equal; box off
    subplot(2,2,3)
    imshowpair(referenceI,movingI, 'Scaling', 'joint');
    subplot(2,2,4)
    imshowpair(referenceI,registeredI, 'Scaling', 'joint');
end

%%


