function [vs_hit_list, vs_miss_list, v_fa_list, v_cr_list, s_hit_list, s_miss_list, none_fa_list, none_cr_list] = plotMontagesPerConditionTactile(opts, vs_hit_dFF, vs_miss_dFF, v_fa_dFF, v_cr_dFF, s_hit_dFF, s_miss_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle)
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');

   
    imagesToDisplay = montageCustom3(opts, vs_hit_dFF, opts.range, opts.step);
    if opts.crop
        if size(vs_hit_dFF, 1) == 512 && size(vs_hit_dFF, 2) == 512
            mask = rot90(opts.outline, -1);
            rectout = cropByBrainMask(mask);
            sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
            sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
            sizeZ = size(imagesToDisplay, 3);
            vs_hit_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                vs_hit_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            vs_hit_list = imagesToDisplay;
        end
    end


    figure('Name', figname);
    tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
    map = colormap_BlueWhiteRed();
    nexttile;
    if opts.crop
        montage(vs_hit_list, 'Size', [1, size(vs_hit_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: Visual + Tactile, outcome: Hit')

    nexttile
    try
        
        imagesToDisplay = montageCustom3(opts, vs_miss_dFF, opts.range, opts.step);
        if opts.crop
            if size(vs_miss_dFF, 1) == 512 && size(vs_miss_dFF,2)==512
                vs_miss_list = zeros([sizeX, sizeY, sizeZ]);
                for i = 1:9
                    vs_miss_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
                end
            else
                vs_miss_list = imagesToDisplay;
            end
            montage(vs_miss_list, 'Size', [1, size(vs_miss_list,3)]);
        else
            montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
        end
        clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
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
   
    if opts.crop
        if size(v_fa_dFF, 1) == 512 && size(v_fa_dFF, 2) == 512
            v_fa_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                v_fa_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            v_fa_list = imagesToDisplay;
        end
        montage(v_fa_list, 'Size', [1, size(v_fa_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: Visual, outcome: FA')

    nexttile
    
       
    imagesToDisplay = montageCustom3(opts, v_cr_dFF, opts.range, opts.step);

    if opts.crop
        if size(v_cr_dFF, 1) == 512 && size(v_cr_dFF, 2) == 512
            v_cr_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                v_cr_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            v_cr_list = imagesToDisplay;
        end
        montage(v_cr_list, 'Size', [1, size(v_cr_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: Visual, outcome: CR')
   

    nexttile
    
    imagesToDisplay = montageCustom3(opts, s_hit_dFF, opts.range, opts.step);
    if opts.crop
        if size(s_hit_dFF, 1) == 512 && size(s_hit_dFF, 2) == 512
            s_hit_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                s_hit_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            s_hit_list = imagesToDisplay;
        end
        montage(s_hit_list, 'Size', [1, size(s_hit_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: Tactile, outcome: Hit')

    nexttile
    try
        imagesToDisplay = montageCustom3(opts, s_miss_dFF, opts.range, opts.step);
        if opts.crop
            if size(s_miss_dFF, 1) == 512 && size(s_miss_dFF, 2) == 512
                s_miss_list = zeros([sizeX, sizeY, sizeZ]);
                for i = 1:9
                    s_miss_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
                end
            else
                s_miss_list = imagesToDisplay;
            end
            montage(s_miss_list, 'Size', [1, size(s_miss_list,3)]);
        else
            montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
        end
        clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
        colormap(map)
        set(gca, 'clim', clims);
        colorbar
        title('Stimulus: Tactile, outcome: Miss')
    catch
        disp('No data')
        s_miss_list = [];
    end
    nexttile
    
    imagesToDisplay = montageCustom3(opts, none_fa_dFF, opts.range, opts.step);
    if opts.crop
        if size(none_fa_dFF, 1) == 512 && size(none_fa_dFF, 2) == 512
            none_fa_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                none_fa_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            none_fa_list = imagesToDisplay;
        end
        montage(none_fa_list, 'Size', [1, size(none_fa_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: None, outcome: FA')

    nexttile

    imagesToDisplay = montageCustom3(opts, none_cr_dFF, opts.range, opts.step);
    if opts.crop
        if size(none_cr_dFF, 1) == 512 && size(none_cr_dFF, 2) ==512 
            none_cr_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                none_cr_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            none_cr_list = imagesToDisplay;
        end
        montage(none_cr_list, 'Size', [1, size(none_cr_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: None, outcome: CR')
    toc

    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
end