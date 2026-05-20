function plotSensoryMapsTactile(v_map_v1, v_map_v2, s_map_v1, s_map_v2, vs_map, figname, savefigtitle)
    map = colormap_BlueWhiteRed();
    figure('Name', figname);
    tiledLayout = tiledlayout(5, 1, 'TileSpacing', 'tight', 'Padding', 'tight');

    nexttile;
    montage(v_map_v1, 'Size', [1, size(v_map_v1,3)]);
    clims = [-prctile(v_map_v1(:), 99), prctile(v_map_v1(:), 99)];
    set(gca, 'clim', clims);
    colormap(map);
    colorbar;
    title('Visual+Tactile Hit - Tactile Hit');

    nexttile;
    montage(v_map_v2, 'Size', [1, size(v_map_v2, 3)]);
    clims = [-prctile(v_map_v2(:), 99), prctile(v_map_v2(:), 99)];
    set(gca, 'clim', clims);
    colormap(map);
    colorbar;
    title('Visual FA - None FA')

    nexttile;
    montage(s_map_v1, 'Size', [1 size(s_map_v1, 3)]);
    clims = [-prctile(s_map_v1(:), 99), prctile(s_map_v1(:), 99)];
    set(gca, 'clim', clims);
    colormap(map);
    colorbar;
    title('Tactile Hit - None FA');

    nexttile;
    montage(s_map_v2, 'Size', [1 size(s_map_v2, 3)]);
    clims = [-prctile(s_map_v2(:), 99), prctile(s_map_v2(:), 99)];
    set(gca, 'clim', clims); 
    colormap(map);
    colorbar;
    title('Visual+Tactile Hit - Visual FA');

    nexttile;
    montage(vs_map, 'Size', [1 size(vs_map, 3)]);
    clims = [-prctile(vs_map(:), 99), prctile(vs_map(:), 99)];
    set(gca, 'clim', clims);
    colormap(map);
    colorbar;
    title('Visual+Tactile Hit - None FA');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
end