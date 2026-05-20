function plotRegistration(reference, moving, registered)
    figure('Name', 'Registration');
    subplot(2,2,1)
    imagesc(reference);
    colormap(gray); axis off; daspect([1 1 1]);
    title('Reference')
        
    subplot(2,2,2)
    imagesc(moving);
    colormap(gray); axis off; daspect([1 1 1])
    title('Moving')
    
    subplot(2,2,3)
    imshowpair(reference,moving, 'Scaling', 'joint');
    axis off; daspect([1 1 1])
    title('Overlay: reference and moving')
    
    subplot(2,2,4)
    imshowpair(reference,registered, 'Scaling', 'joint');
    daspect([1 1 1])
    axis off;
    title('Overlay: reference and registered')
end