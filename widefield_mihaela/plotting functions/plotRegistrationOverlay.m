function plotRegistrationOverlay(reference, registered)
    figure('Name', 'Registration overlay');
%     subplot(2,2,1)
%     imagesc(movingI);
%     colormap(gray); axis equal; box off
%         
%     subplot(2,2,2)
%     imagesc(referenceI);
%     colormap(gray); axis equal; box off
%     subplot(2,2,3)
%     imshowpair(referenceI,movingI, 'Scaling', 'joint');
%     subplot(2,2,4)
    imshowpair(reference,registered, 'Scaling', 'joint');
    daspect([1 1 1])
    axis off
end