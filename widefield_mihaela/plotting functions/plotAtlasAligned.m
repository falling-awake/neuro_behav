function plotAtlasAligned(reference, registered)
    fig = clf();
    ax1 = axes(fig);
    ax2 = copyobj(ax1, fig);
    imagesc(ax1, reference)
    colormap(ax1, 'gray')
    imagesc(ax2, registered, 'AlphaData', 0.2)
    colormap(ax2, 'prism')
    ax2.UserData = linkprop([ax1,ax2], {'Position', 'InnerPosition', 'DataAspectRatio', 'xtick', 'ytick', 'ydir', 'xdir', 'xlim', 'ylim'});
    ax2.Visible = 'off';
    ax1.Visible = 'off';
    daspect([1 1 1])
end