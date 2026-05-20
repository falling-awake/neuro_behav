function [vs_hit_list, vs_miss_list, v_fa_list, v_cr_list, s_hit_list, s_miss_list, none_fa_list, none_cr_list] = plotMontagesPerCondition(opts, vs_hit_dFF, vs_miss_dFF, v_fa_dFF, v_cr_dFF, s_hit_dFF, s_miss_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle)
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');

   
    imagesToDisplay = montageCustom3(opts, vs_hit_dFF, opts.range, opts.step);
    vs_hit_list = imagesToDisplay;
    figure('Name', figname);
    tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
    map = colormap_BlueWhiteRed();
    nexttile;
    
    montage(vs_hit_list, 'Size', [1, size(vs_hit_list,3)]);
    
    clims = [-prctile(vs_hit_list(:), 99) prctile(vs_hit_list(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: Visual + Tactile, outcome: Hit')

    nexttile
    try
        
        imagesToDisplay = montageCustom3(opts, vs_miss_dFF, opts.range, opts.step);
        vs_miss_list = imagesToDisplay;
        montage(vs_miss_list, 'Size', [1, size(vs_miss_list,3)]);
       
        clims = [-prctile(vs_miss_list(:), 99) prctile(vs_miss_list(:),99)];
        colormap(map)
        set(gca, 'clim', clims);
        colorbar
        title('Stimulus: Visual + Tactile, outcome: Miss')
    catch
        disp('No data')
        vs_miss_list = [];
    end

    nexttile
    
    imagesToDisplay = montageCustom3(opts, v_fa_dFF, opts.range, opts.step);
    v_fa_list = imagesToDisplay;
    montage(v_fa_list, 'Size', [1, size(v_fa_list,3)]);
    clims = [-prctile(v_fa_list(:), 99) prctile(v_fa_list(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    if strcmp(opts.context, 'visual')
        title('Stimulus: Visual, outcome: Hit')
    else
        title('Stimulus: Visual, outcome: FA')
    end

    nexttile
    
       
    imagesToDisplay = montageCustom3(opts, v_cr_dFF, opts.range, opts.step);
    v_cr_list = imagesToDisplay;
    montage(v_cr_list, 'Size', [1, size(v_cr_list,3)]);
    
    clims = [-prctile(v_cr_list(:), 99) prctile(v_cr_list(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    if strcmp(opts.context, 'visual')
        title('Stimulus: Visual, outcome: Miss')
    else
        title('Stimulus: Visual, outcome: CR')
    end

   

    nexttile
    imagesToDisplay = montageCustom3(opts, s_hit_dFF, opts.range, opts.step);
    s_hit_list = imagesToDisplay;
    montage(s_hit_list, 'Size', [1, size(s_hit_list,3)]);
    
    clims = [-prctile(s_hit_list(:), 99) prctile(s_hit_list(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    if strcmp(opts.context, 'visual')
        title('Stimulus: Tactile, outcome: FA')
    else
        title('Stimulus: Tactile, outcome: Hit')
    end

    nexttile
    try
        imagesToDisplay = montageCustom3(opts, s_miss_dFF, opts.range, opts.step);
        s_miss_list = imagesToDisplay;
        montage(s_miss_list, 'Size', [1, size(s_miss_list,3)]);
        
        clims = [-prctile(s_miss_list(:), 99) prctile(s_miss_list(:),99)];
        colormap(map)
        set(gca, 'clim', clims);
        colorbar
        if strcmp(opts.context, 'visual')
            title('Stimulus: Tactile, outcome: CR')
        else
            title('Stimulus: Tactile, outcome: Miss')
        end

    catch
        disp('No data')
        s_miss_list = [];
    end
    nexttile
    
    imagesToDisplay = montageCustom3(opts, none_fa_dFF, opts.range, opts.step);
    none_fa_list = imagesToDisplay;
    montage(none_fa_list, 'Size', [1, size(none_fa_list,3)]);
    
    clims = [-prctile(none_fa_list(:), 99) prctile(none_fa_list(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: None, outcome: FA')

    nexttile

    imagesToDisplay = montageCustom3(opts, none_cr_dFF, opts.range, opts.step);
    none_cr_list = imagesToDisplay;
    montage(imagesToDisplay, 'Size', [1, size(none_cr_list,3)]);
    
    clims = [-prctile(none_cr_list(:), 99) prctile(none_cr_list(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: None, outcome: CR')
    

    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
end