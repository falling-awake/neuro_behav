function [v_hit_list, v_miss_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisualTwoStim(opts, v_hit_dFF, v_miss_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle)
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');

   
    imagesToDisplay = montageCustom3(opts, v_hit_dFF, opts.range, opts.step);
    if opts.crop
        if size(v_hit_dFF, 1) == 512 && size(v_hit_dFF, 2) == 512
            mask = rot90(opts.outline, -1);
            rectout = cropByBrainMask(mask);
            sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
            sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
            sizeZ = size(imagesToDisplay, 3);
            v_hit_list = zeros([sizeX, sizeY, sizeZ]);
            for i = 1:9
                v_hit_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
            end
        else
            v_hit_list = imagesToDisplay;
        end
    end


    figure('Name', figname);
    tiledLayout = tiledlayout(4, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
    map = colormap_BlueWhiteRed();
    nexttile;
    if opts.crop
        montage(v_hit_list, 'Size', [1, size(v_hit_list,3)]);
    else
        montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    end
    clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
    colormap(map)
    set(gca, 'clim', clims);
    colorbar
    title('Stimulus: Visual, outcome: Hit')

    nexttile
    try      
        imagesToDisplay = montageCustom3(opts, v_miss_dFF, opts.range, opts.step);
        if opts.crop
            if size(v_miss_dFF, 1) == 512 && size(v_miss_dFF, 2) == 512
                v_miss_list = zeros([sizeX, sizeY, sizeZ]);
                for i = 1:9
                    v_miss_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
                end
            else
                v_miss_list = imagesToDisplay;
            end
            montage(v_miss_list, 'Size', [1, size(v_miss_list,3)]);
        else
            montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
        end
        clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
        colormap(map)
        set(gca, 'clim', clims);
        colorbar
        title('Stimulus: Visual, outcome: Miss')
    catch
        disp('No data')
        v_miss_list = [];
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
        if size(none_cr_dFF, 1) == 512 && size(none_cr_dFF, 2) == 512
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