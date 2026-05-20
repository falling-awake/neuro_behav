
current_folder = mfilename('fullpath');
if contains(current_folder,'LiveEditorEvaluationHelper')
    current_folder = matlab.desktop.editor.getActiveFilename;
end
disp(current_folder);
current_folder = fileparts(current_folder);
cd(current_folder)
disp(current_folder);
root_folder = fileparts(current_folder);
addpath(genpath(root_folder));
%%
analysis_folder = 'E:\data\analysis';
session_name = '231213_MG022_smooth_monocular__no_cam_MG';
masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
BW = masks.BW;
stack = load([analysis_folder, '\' session_name '.mat']);
opts = load([analysis_folder '\' session_name '\' 'behaviour_imaging_synched.mat']);
atlas = load([analysis_folder '\' session_name '\registered_map_bothHS.mat']);
opts.registered = atlas.registered;
opts.region_acronyms = atlas.region_acronyms;
outline = opts.registered;
outline(find(opts.registered)) = 1;
opts.outline = outline;
opts.rectout = cropByBrainMask(opts.outline);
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
    %%
    outline_map = imcrop(opts.outline_map, opts.rectout);
    % plot bar plot
    visual = getAverageConditionStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
    tactile = getAverageConditionStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
    vistact = getAverageConditionStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
    none = getAverageConditionStack(stack, opts, baseline_range, 'none', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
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
    savefigtitle = fullfile(analysis_folder, session_name, 'montage_stack_noLicks_02s-0.6s_0.5_downsampledF0_2pF0');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
end
clear all
close all