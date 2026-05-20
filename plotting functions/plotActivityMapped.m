function plotActivityMapped(opts, image, figureName, clims)
    figure('Name', figureName)
    fig = clf();
    ax1 = axes(fig);
    ax2 = copyobj(ax1, fig);
    try
        imagesc(ax1, image.*opts.outline)
    catch
        imagesc(ax1, image)
    end
        
    clim(clims);
    colorbar;
    colormap(ax1, 'parula')
    outline = diff(round(opts.registered, 4));
    outline(outline~=0) = 1;
    imagesc(ax2, outline, 'AlphaData', 0.2)
    colormap(ax2, 'gray')
    ax2.UserData = linkprop([ax1,ax2], {'Position', 'InnerPosition', 'DataAspectRatio', 'xtick', 'ytick', 'ydir', 'xdir', 'xlim', 'ylim'});
    ax2.Visible = 'off';
    ax1.Visible = 'off';
    daspect([1 1 1])
end