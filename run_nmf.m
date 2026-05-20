current_folder = mfilename('fullpath');
if contains(current_folder,'LiveEditorEvaluationHelper')
    current_folder = matlab.desktop.editor.getActiveFilename;
end
disp(current_folder);
root_folder = fileparts(current_folder);
addpath(genpath(root_folder));

analysis_folder = 'E:\data\analysis';
sessions = {'240325_MG025_rewardTactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG'};
for sess = 1:length(sessions)
    session_name = sessions{sess};
    stack = load(fullfile(analysis_folder, [session_name '.mat']));
    masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
    atlas = load(fullfile(analysis_folder, session_name,'registered_map_bothHS.mat'));
    registered = atlas.registered;
    region_acronyms = atlas.region_acronyms;
    outline = registered;
    outline(find(registered)) = 1;
    outline_map = round(diff(registered),1);
    outline_map2 = outline_map;
    inds = find(outline_map);
    inds_zero = find(outline_map == 0);
    outline_map2(inds) = 0;
    outline_map2(inds_zero) = 1;
    outline_map2(end+1,:) = 1;
    outline_map = outline_map2;
    clear inds inds_zero outline_map2
    rectout = cropByBrainMask(outline);
    outline_map_cropped = imcrop(outline_map, rectout);
    outline_cropped = imcrop(outline, rectout);
    
    [~, std_data] = getMeanSTDStack(stack);
    stack = normalizeStack(stack, std_data);
    BW = masks.BW;
    shapes = size(stack.dFF);
    tic
    if exist('BW', 'var')
        BW = double(BW);
        BW(BW==0) = NaN;
        BW_flat = reshape(BW, [size(stack.dFF, 1)*size(stack.dFF, 2), 1]);
        Options = statset('UseParallel', 0);
        n_components = 20;
        ind_inf = ~isfinite(stack.dFF);
        stack.dFF(ind_inf) = 0;
        stack.dFF(stack.dFF<0)=0;
        stack_reshaped = reshape(stack.dFF, [shapes(1)*shapes(2) shapes(3)]);
        clear stack
    
        twoPerct = prctile(stack_reshaped, 2, 'all');
        if twoPerct < 0
            stack_reshaped = stack_reshaped - twoPerct;
        end
        stack_reshaped(stack_reshaped < 0) = 0;
        stack_reshaped(isnan(BW_flat),:)=0;
        stack_reshaped(isnan(stack_reshaped)) = 0;
        stack_reshaped(isinf(stack_reshaped)) = 0;
        [W, H, D] = nnmf(stack_reshaped, n_components, 'options', Options);
        nmf_time = toc;
        fprintf('NMF on full video took %.2f minutes. \n', nmf_time/60)
    
        fig = figure('Name', 'NMF Components top 10');
        tile = tiledlayout('flow');
        tile.Padding = "compact";
        tile.TileSpacing = "tight";
        fig.WindowState = 'maximized';
        Wc=reshape(W,shapes(1),shapes(2),n_components);
        for cc = 1:n_components
            nexttile
            img_data = squeeze(Wc(:,:,cc))';
            h = imagesc(img_data.*outline_map_cropped'.*outline_cropped');
            set(h, 'AlphaData', ~isnan(img_data))
            % clim([0,0.5])
            colormap(brewermap(128, '*Spectral'))
            daspect([1,1,1])
            colorbar
            xticks([])
            yticks([])
            title(sprintf('C:%d', cc))
        end
        sgtitle(sprintf('%s - NNMF: %d components', session_name, n_components), 'interpreter', 'none')
        savefigtitle = fullfile(analysis_folder, session_name, 'nmf_components');
        savefig([savefigtitle '.fig'])
        saveas(gcf, [savefigtitle '.png'])
    end
    savematname = fullfile(analysis_folder, session_name, 'NNMF_components.mat');
    save(savematname, 'W', 'H', 'D', 'n_components', '-v7.3');
    clear stack W H D Wc
    close all
end
