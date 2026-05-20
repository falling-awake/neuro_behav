function runAnalysis(session_dir, analysis_folder, session_name)
    mapping = tic;
    % checks if there is behaviour and/or alignment data ready
    if isfile(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'))
        opts = load(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'));
        if isfile(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'))
            atlas = load(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'));
            opts.registered = atlas.registered;
            opts.region_acronyms = atlas.region_acronyms;
            outline = opts.registered;
            outline(find(opts.registered)) = 1;
            opts.outline = outline;
            opts.rectout = cropByBrainMask(opts.outline);
        else
            disp('No atlas aligned for this session yet, will proceed to original image frame sizes');
        end
    else
        disp('No behavioral variables have been extracted!');
    end
     
    shapes = getStackShape(session_dir);
    if round(opts.fps) == 50
        opts.downsample = true;
    else
        opts.downsample = false;
    end
    if exist('opts', 'var')
        if isfield(opts, 'rectout')
            rectout = opts.rectout;
            im_shape = [round(rectout(4))+1, round(rectout(3))+1];
            shapes = [im_shape shapes(end)];
            if opts.downsample
                shapes(end) = ceil(shapes(end)/2);
            end
            stack = getMemoryMappedSession('shapes', shapes, 'session_dir', session_dir, 'rectout', opts.rectout, 'downsample', opts.downsample);
        end
    else
        stack = getMemoryMappedSession('shapes', shapes, 'session_dir', session_dir, 'downsample', opts.downsample);
    end
    end_time = toc(mapping);
    fprintf('Mapping took %f minutes \n', end_time/60)
    if isfile(fullfile(analysis_folder, session_name, 'masks.mat'))
        masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
        rectout_background = masks.rectout_background;
        BW = masks.BW;
    end
    % load tif, average it, manually crop a small dark region of the image (outside of the brain, avoid corners of the image)
    if ~exist('rectout_background', 'var')
        tif_files = dir(fullfile(session_dir, '*.tif'));
        reference = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
        reference_avg = mean(reference, 3);
        reference_avg=(reference_avg-min(reference_avg(:)))./(max(reference_avg(:))-min(reference_avg(:)));
        figure
        imshow(reference_avg)
        impixelinfo;
        [cropped, rectout_background] = imcrop;
    end
    % create another memory map containing only the background (selected region from above cell) (runs in about 10-15 min min)
    mapping_background = tic;
    bg_shape = [round(rectout_background(4)), round(rectout_background(3))];
    shapes_background = [bg_shape shapes(end)];
    stack_background = getMemoryMappedSession('shapes', shapes_background, 'session_dir', session_dir, 'rectout', rectout_background, 'output_file', 'stack_background.dat', 'downsample', opts.downsample);
    end_time = toc(mapping_background);
    fprintf('Mapping background took %f minutes \n', end_time/60)
    
    %filtering 
    inds = [1, size(stack.Data.frames , 3)];
    
    filter_start = tic;
    stack = rolling_shutter_2Dfft_filtering(stack, shapes, inds);
    filter_end = toc(filter_start);
    fprintf('FFT took %f minutes \n', filter_end/60)
    
    % Background time series from stack, subtract background from brain stack, calculate f_zero (8th percentile) and apply dFF
    
    start_background = tic;
    background_signal = getBackgroundTimeseriesFromStack(stack_background);
    end_time = toc(start_background);
    fprintf('Extracting background timeseries took %f minutes \n', end_time/60)
    
    % subtract background from brain signal (takes abou 100 sec. Can be sped up by specifying sizeChunk as name-value input pair, default is 500)
    start_time = tic;
    stack = subtractBackgroundTimeseriesStack(stack, background_signal);
    end_time = toc(start_time);
    fprintf('Subtracting background timeseries took %f minutes \n', end_time/60)
    
    % calculate f_zero based on 8th percentile (takes about 40 sec. Can be sped up by specifying sizeChunk as name-value input pair, default is 500 - uses 60% of CPU here)
    % f_zero = calculateFZeroStack(stack);
    %
    start_time = tic;
    minutes_window_f0 = 1;
    if opts.downsample
        opts.fps = round(opts.fps/2);
        window_size = minutes_window_f0*60*round(opts.fps);
    else
        window_size = minutes_window_f0*60*round(opts.fps);
    end
    
    tic
    % f_zero = calculateFZeroStack(stack);
    % stack = applydFFStack(stack, f_zero);
    % stack = calculateMovingFZero(stack, 'window_size', window_size); % downsampled written down, test asap!
    stack = calculateMovingFZeroDownsampled(stack, 'window_size', window_size, 'downsample_factor', 10);
    toc
    end_time = toc(start_time);
    fprintf('dFF computation took %f minutes \n', end_time/60)
    dFF = stack.Data.frames;
    save(fullfile(analysis_folder, [session_name '.mat']), 'dFF', '-v7.3')
    clear dFF
    % extract ROIs
    
    % dFF montage
    if isfield(opts, 'registered')
        montage_start = tic;
        opts.N_TRIALS = sum(~cellfun(@isempty, opts.stack_idx));
        opts = getPreStim(opts);
        opts = getStimDuration(opts);
        opts = getActiveTrials(opts, 20); % window_size = 20
        outline_map = round(diff(opts.registered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
        outline_map2(512,512) = 1;
        opts.outline_map = outline_map2;
        opts.fps = double(opts.fps);
        if opts.fps == 0
            opts.fps = double(25);
        end
        opts.stimStartFrame = round(opts.preStim*opts.fps);
        opts.analysis_folder = analysis_folder;
        opts.session = session_name;
        baseline_range = [-1.8 -0.8];
        outline_map = imcrop(opts.outline_map, rectout);
        % plot bar plot
        visual = getAverageConditionStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
        tactile = getAverageConditionStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
        vistact = getAverageConditionStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
        none = getAverageConditionStack(stack, opts, baseline_range, 'none', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
%         visual = getAverageConditionStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0);
%         tactile = getAverageConditionStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0);
%         vistact = getAverageConditionStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0);
%         none = getAverageConditionStack(stack, opts, baseline_range, 'none', 'stim_period_no_licks', 0);
        timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6];
        
        montage_visual = zeros(size(visual, 2), size(visual, 1), length(timepoints)-1);
        montage_tactile = zeros(size(tactile, 2), size(tactile, 1), length(timepoints)-1);
        montage_none = zeros(size(none, 2), size(none, 1), length(timepoints)-1);
        montage_vistact = zeros(size(vistact, 2), size(vistact, 1), length(timepoints)-1);
        
        for i = 1:length(timepoints)-1
            montage_visual(:,:, i) = rot90(squeeze(mean(visual(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
            montage_tactile(:,:, i) = rot90(squeeze(mean(tactile(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
            montage_vistact(:,:, i) = rot90(squeeze(mean(vistact(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
            montage_none(:,:, i) = rot90(squeeze(mean(none(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        end
        
        fig = figure('Name', 'dF/F Montage');
        titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms', '550ms'};
        tt = tiledlayout(4, 1, 'TileSpacing', 'tight');
        fig.WindowState = 'maximized';
        cmap = colormap_BlueWhiteRed();
        color_limit = [-0.01, 0.01]; % explore the effect of this on the plot
        constant = length(timepoints)-1;
        for i = 1:4
    %         subaxis(4,constant,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
            subplot(4,1,1)
            montage(montage_visual, 'Size', [1, size(montage_visual, 3)]);
            colormap(cmap);
            daspect([1 1 1])
            set(gca, 'clim', color_limit);
            axis off
            title('Visual stimulus', 'FontSize',16);
        
    %         subaxis(4,constant,i+constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
            subplot(4,1,2)
            montage(montage_tactile, 'Size', [1, size(montage_tactile, 3)]);
    %         imagesc(rot90(squeeze(montage_tactile(:,:,i)).*outline_map.*BW, -1));
            colormap(cmap);
            daspect([1 1 1])
            set(gca, 'clim', color_limit);
            axis off
            title('Tactile stimulus', 'FontSize',16);
        
    %         subaxis(4,constant,i+2*constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    %         imagesc(rot90(squeeze(montage_vistact(:,:,i)).*outline_map.*BW, -1));
            subplot(4,1,3)
            montage(montage_vistact, 'Size', [1, size(montage_vistact, 3)]);
            colormap(cmap);
            daspect([1 1 1])
            set(gca, 'clim', color_limit);
            axis off
            title('Visual + Tactile Stimulus', 'FontSize',16);
        
    %         subaxis(4,constant,i+3*constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    %         imagesc(rot90(squeeze(montage_none(:,:,i)).*outline_map.*BW, -1));
            subplot(4,1,4)
            montage(montage_none, 'Size', [1,size(montage_none, 3)]);
            colormap(cmap);
            daspect([1 1 1])
            set(gca, 'clim', color_limit);
            axis off
            title('None stimulus (gray screen)', 'FontSize',16);
        end
        h = axes(fig,'visible','off'); 
        c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
        colormap(c,cmap)
        caxis(h, color_limit); 
        savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_stack_noLicks_02s-0.6s_0.5_downsampledF0_2pF0');
        savefig([savefigtitle '.fig'])
        saveas(gcf, [savefigtitle '.png'])
    else
        disp('This operation cannot be performed because atlas alignment data is missing');
    end
    
    % NMF
%     fprintf('Std computation for normalization')
%     [~, std_data] = getMeanSTDStack(stack);
%     % std_data = computeMovingSTDStack(stack, 1500);
%     start_time = tic;
%     stack = normalizeStack(stack, std_data);
%     end_time = toc(start_time);
%     fprintf('Normalization (unit variance) took %f minutes \n', end_time/60);
%     opts.analysis_folder = analysis_folder;
%     opts.session = session_name;
%     tic
%     if exist('BW', 'var')
%         BW = double(BW);
%         BW(BW==0) = NaN;
%         BW_flat = reshape(BW, [size(stack.Data.frames, 1)*size(stack.Data.frames, 2), 1]);
%         Options = statset('UseParallel', 0);
%         n_components = 20;
%         ind_inf = ~isfinite(stack.Data.frames);
%         stack.Data.frames(ind_inf) = 0;
%         stack.Data.frames(stack.Data.frames<0)=0;
%         stack_reshaped = reshape(stack.Data.frames, [shapes(1)*shapes(2) shapes(3)]);
%     
%         twoPerct = prctile(stack_reshaped, 2, 'all');
%         if twoPerct < 0
%             stack_reshaped = stack_reshaped - twoPerct;
%         end
%         stack_reshaped(stack_reshaped < 0) = 0;
%         stack_reshaped(isnan(BW_flat),:)=0;
%         stack_reshaped(isnan(stack_reshaped)) = 0;
%         stack_reshaped(isinf(stack_reshaped)) = 0;
%         [W, H, D] = nnmf(stack_reshaped, n_components, 'options', Options);
%         nmf_time = toc;
%         fprintf('NMF on full video took %.2f minutes. \n', nmf_time/60)
%     
%         fig = figure('Name', 'NMF Components top 10');
%         tile = tiledlayout('flow');
%         tile.Padding = "compact";
%         tile.TileSpacing = "tight";
%         fig.WindowState = 'maximized';
%         Wc=reshape(W,shapes(1),shapes(2),n_components);
%         for cc = 1:n_components
%             nexttile
%             img_data = squeeze(Wc(:,:,cc))';
%             h = imagesc(img_data);
%             set(h, 'AlphaData', ~isnan(img_data))
%             % clim([0,0.5])
%             colormap(brewermap(128, '*Spectral'))
%             daspect([1,1,1])
%             colorbar
%             xticks([])
%             yticks([])
%             title(sprintf('C:%d', cc))
%         end
%         sgtitle(sprintf('%s - NNMF: %d components', session_name, n_components), 'interpreter', 'none')
%         savefigtitle = fullfile(opts.analysis_folder, opts.session, 'nmf_components');
%         savefig([savefigtitle '.fig'])
%         saveas(gcf, [savefigtitle '.png'])
%     end
%     
%     savematname = fullfile(opts.analysis_folder, opts.session, 'NNMF_components.mat');
%     save(savematname, 'W', 'H', 'D', 'n_components', '-v7.3');

    if isfield(opts, 'registered')
        opts.N_TRIALS = sum(~cellfun(@isempty, opts.stack_idx));
        opts = getPreStim(opts);
        opts = getStimDuration(opts);
        opts = getActiveTrials(opts, 20); % window_size = 20
        outline_map = round(diff(opts.registered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
        outline_map2(512,512) = 1;
        opts.outline_map = outline_map2;
        opts.fps = double(opts.fps);
        baseline_range = [-1.8 -0.8];
    
        start_time = tic;
        ROI_mat = getROIMatFromStack(stack, opts); % trials by regions by time
        end_time = toc(start_time);
        fprintf('ROI mat computation took %f minutes \n', end_time/60)
        save(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF_bothHS.mat'), 'ROI_mat');
    end
    
    % create ROI trial matrix and save in corresponding analysis folder
    
    
    clear all
    close all
    delete('*.dat')
end