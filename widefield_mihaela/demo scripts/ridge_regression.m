% assuming code follow my structure, this cell add to the path all folders
% of widefield_mihaela

% debugging on 240124 MG024 tactile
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

% select recording session folder to be mapped (runs in about 15 min)
session_dir = uigetdir('E:\data\1photon\raw\'); % session + run, merging multiple runs is not yet supported
analysis_folder = 'E:\data\analysis';
session_parts = split(session_dir, '\');
session_name = session_parts{end-1};
both_hemispheres = false;
% checks if there is behaviour and/or alignment data ready
if isfile(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'))
    disp('Loading behavioral components from the rigs sensors');
    opts = load(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'));
    if isfile(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'))
        atlas = load(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'));
        opts.registered = atlas.registered;
        opts.region_acronyms = atlas.region_acronyms;
        outline = opts.registered;
        outline(find(opts.registered)) = 1;
        opts.outline = outline;
        opts.rectout = cropByBrainMask(opts.outline);
        both_hemispheres = true;
    elseif isfile(fullfile(analysis_folder, session_name, '\registered_map.mat'))
        disp('Single hemisphere registration present, continuing to work on one hemishephere');
        keyboard;
        atlas = load(fullfile(analysis_folder, session_name, '\registered_map.mat'));
        opts.registered = atlas.registered;
        opts.region_acronyms = atlas.region_acronyms;
    else
        disp('No atlas aligned for this session yet, you will be prompted to manually select cortex ROI via imcrop');
    end
else
    disp('No behavioral variables have been extracted!');
end
try
    opts.N_TRIALS = sum((~cellfun(@isempty, opts.stack_idx))&logical(opts.imaged));
catch
    opts.N_TRIALS = min(sum(~cellfun(@isempty, opts.stack_idx)), sum(opts.imaged));
end
opts = getPreStim(opts);
opts = getStimDuration(opts);
opts = getActiveTrials(opts, 20); % window_size = 20
if ~isfield(opts, 'fps')
    timing = opts.trial_timing{1}.trial_end-opts.trial_timing{1}.pre_stim;
    n_frames = opts.n_frames(1);
    opts.fps = floor(n_frames/timing);
end
opts.fps = double(opts.fps);
baseline_range = [-1.8 -0.8];
opts.stack_idx = opts.stack_idx(1:opts.N_TRIALS);
if isfield(opts, 'licks')
    opts.licks = opts.licks(1:opts.N_TRIALS);
end
opts.stimulus = opts.stimulus(1:opts.N_TRIALS);
opts.outcome = opts.outcome(1:opts.N_TRIALS);
opts.n_frames = opts.n_frames(1:opts.N_TRIALS);
opts.photo_frame_idx = opts.photo_frame_idx(1:opts.N_TRIALS);
opts.trial_timing = opts.trial_timing(1:opts.N_TRIALS);
if any(strcmp(opts.stimulus, 'visual') & strcmp(opts.outcome, 'H'))  opts.context = 'visual'; else opts.context = 'tactile'; end

% memory map session to 2D takes same amount of time as 3D (15 min): if dFF
% mat file exists, load it
if isfile(fullfile(analysis_folder, [session_name '.mat']))
    disp('Loading existing dFF mat file');
    keyboard;
    stack = load(fullfile(analysis_folder, [session_name '.mat']));
    if isfield(stack, 'image_height')
        image_height = stack.image_height;
        image_width = stack.image_width;
        num_frames = size(stack.dFF, 2);
    else
        image_height = size(stack.dFF, 1);
        image_width = size(stack.dFF, 2);
        num_frames = size(stack.dFF, 3);
    end
    if isfield(opts, 'registered')
        if both_hemispheres
            disp('Loading atlas both hemispheres');
            atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
        else
            disp('Loading atlas left hemisphere');
            atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_lh_resmatch.mat'));
        end
        reference = atlas.maskall;
        % registration warning turned into an error
        s = warning('error', 'images:imregcorr:weakPeakCorrelation');
        try
            rot_90_right = false;
            t_form = imregcorr(opts.registered, reference); % opts.registered is to be registered back to the atlas (reference)
            atlasRegistered = imwarp(opts.registered,t_form, 'OutputView', imref2d(size(reference))); 
        catch
            reference(reference==1) = 0;
            reference(reference<2) = 0;
            tmp = opts.registered;
            tmp(tmp==1) = 0;
            tmp(tmp<2) = 0;
            tmp = rot90(tmp, -1);
            t_form = imregcorr(tmp, reference);
            atlasRegistered = imwarp(tmp,t_form, 'OutputView', imref2d(size(reference)));
            opts.registered = tmp;
            rot_90_right = true;
        end
        opts.atlasRegistered = atlasRegistered;
        outline = atlasRegistered;
        outline(find(atlasRegistered)) = 1;
        opts.outline = outline;
        opts.rectout = cropByBrainMask(opts.outline);
        outline_map = round(diff(opts.atlasRegistered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
        outline_map2(:,end) = 1;
        opts.outline_map = outline_map2;
    end

    if isfile(fullfile(analysis_folder, session_name, 'masks.mat'))
        masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
        rectout_background = masks.rectout_background;
        BW = masks.BW;
        if rot_90_right
            BW = rot90(BW, -1);
        end
        if length(size(stack.dFF)) == 2
            BW = imwarp(BW,t_form, 'OutputView', imref2d(size(reference)));   
            BW = imcrop(BW, opts.rectout);
        end
        % if BW is in original dimensions, crop
        if size(BW,1) == size(BW,2)
            if isfield(opts, 'rectout')
                BW = imcrop(BW, opts.rectout);
            else
                opts.rectout = cropByBrainMask(opts.outline);
                BW = imcrop(BW, opts.rectout);
            end
        elseif exist('image_height', 'var') && (size(BW,1) == image_height +1)
            BW(1,:) = [];
        end
    end
    
else
    if isfield(opts, 'registered')
        if both_hemispheres
            disp('Loading atlas both hemispheres');
            atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
        else
            disp('Loading atlas left hemisphere');
            atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_lh_resmatch.mat'));
        end
        reference = atlas.maskall;
        % registration warning turned into an error
        s = warning('error', 'images:imregcorr:weakPeakCorrelation');
        try
            rot_90_right = false;
            t_form = imregcorr(opts.registered, reference); % opts.registered is to be registered back to the atlas (reference)
            atlasRegistered = imwarp(opts.registered,t_form, 'OutputView', imref2d(size(reference))); 
        catch
            reference(reference==1) = 0;
            reference(reference<2) = 0;
            tmp = opts.registered;
            tmp(tmp==1) = 0;
            tmp(tmp<2) = 0;
            tmp = rot90(tmp, -1);
            t_form = imregcorr(tmp, reference);
            atlasRegistered = imwarp(tmp,t_form, 'OutputView', imref2d(size(reference)));
            opts.registered = tmp;
            rot_90_right = true;
        end
        opts.atlasRegistered = atlasRegistered;
        outline = atlasRegistered;
        outline(find(atlasRegistered)) = 1;
        opts.outline = outline;
        opts.rectout = cropByBrainMask(opts.outline);
        outline_map = round(diff(opts.atlasRegistered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
        outline_map2(:,end) = 1;
        opts.outline_map = outline_map2;
    end
    shapes = getStackShape(session_dir);
    mapping = tic;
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
            image_height = shapes(1);
            image_width = shapes(2);
            num_frames = shapes(3);
            if opts.downsample
                shapes(end) = ceil(shapes(end)/2);
            end
            shapes = [image_height*image_width, num_frames];
            if exist('t_form', 'var')
                disp('Starting memory mapping the data');
                stack = getMemoryMappedRegisteredSession('shapes', shapes,'t_form', t_form, 'session_dir', session_dir, 'rectout', opts.rectout, 'output_file', 'stack.dat', 'downsample', opts.downsample, 'rot_90_right', rot_90_right);
            else
                disp('Starting memory mapping the data');
                stack = getMemoryMappedRegisteredSession('shapes', shapes, 'session_dir', session_dir, 'rectout', opts.rectout, 'output_file', 'stack.dat', 'downsample', opts.downsample, 'rot_90_right', rot_90_right);
            end
    %         stack = getMemoryMappedSession('shapes', shapes, 'session_dir', session_dir, 'rectout', opts.rectout, 'downsample', opts.downsample);
        else
            figure('Name', 'Brain ROI crop')
            disp('Manual Brain ROI crop (rectangle)')
            cd(session_dir)
            tif_files = dir('*.tif');
            tif = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
            tif_avg = mean(tif, 3);
            tif_avg=(tif_avg-min(tif_avg(:)))./(max(tif_avg(:))-min(tif_avg(:)));
            imshow(tif_avg);
            title('Draw rectangle around cortex, right click - crop');
            daspect([1 1 1]);
            [cropped, opts.rectout] = imcrop;
            im_shape = size(cropped);
            
            shapes = [im_shape shapes(end)];
            image_height = shapes(1);
            image_width = shapes(2);
            num_frames = shapes(3);
            if opts.downsample
                shapes(end) = ceil(shapes(end)/2);
            end
            shapes = [image_height*image_width, num_frames];
            if exist('t_form', 'var')
                disp('Starting memory mapping the data');
                stack = getMemoryMappedRegisteredSession('shapes', shapes,'t_form', t_form, 'session_dir', session_dir,'rectout', opts.rectout, 'output_file', 'stack.dat', 'downsample', opts.downsample);
            else
                disp('Staring memory mapping the data')
                stack = getMemoryMappedRegisteredSession('shapes', shapes, 'session_dir', session_dir, 'rectout', opts.rectout, 'output_file', 'stack.dat', 'downsample', opts.downsample);
            end
        end
    else
        figure('Name', 'Brain ROI crop')
        cd(session_dir)
        tif_files = dir('*.tif');
        tif = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
        tif_avg = mean(tif, 3);
        tif_avg=(tif_avg-min(tif_avg(:)))./(max(tif_avg(:))-min(tif_avg(:)));
        imshow(tif_avg);
        title('Draw rectangle around cortex, right click - crop');
        daspect([1 1 1]);
        [cropped, opts.rectout] = imcrop;
        im_shape = size(cropped);
            
        shapes = [im_shape shapes(end)];
        image_height = shapes(1);
        image_width = shapes(2);
        num_frames = shapes(3);
        shapes = [image_height*image_width, num_frames];
        if exist('t_form', 'var')
            disp('Starting memory mapping the data');
            stack = getMemoryMappedRegisteredSession('shapes', shapes,'t_form', t_form, 'session_dir', session_dir, 'rectout', opts.rectout,'output_file', 'stack.dat', 'downsample', opts.downsample);
        else
            disp('Starting memory mapping the data');
            stack = getMemoryMappedRegisteredSession('shapes', shapes, 'session_dir', session_dir, 'rectout', opts.rectout,'output_file', 'stack.dat', 'downsample', opts.downsample);
        end
    end
    end_time = toc(mapping);
    fprintf('Mapping took %f minutes \n', end_time/60)
    
    % filter FFT in 2D takes 10 min
    filter_start = tic;
    stack = rolling_shutter_2DStack_filtering(stack, [image_height, image_width, num_frames]);
    filter_end = toc(filter_start);
    fprintf('FFT took %f minutes \n', filter_end/60)
    
    %  background calculation unchanged
    if isfile(fullfile(analysis_folder, session_name, 'masks.mat'))
        masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
        rectout_background = masks.rectout_background;
        BW = masks.BW;
        if rot_90_right
            BW = rot90(BW, -1);
        end
        % if BW is in original dimensions, crop
        if size(BW,1) == size(BW,2)
            if isfield(opts, 'rectout')
                BW = imwarp(BW,t_form, 'OutputView', imref2d(size(reference)));   
                BW = imcrop(BW, opts.rectout);
            else
                opts.rectout = cropByBrainMask(opts.outline);
                BW = imcrop(BW, opts.rectout);
            end
        elseif size(BW,1) == image_height +1
            BW(1,:) = [];
        end
    end
%     keyboard;
    if ~exist('rectout_background', 'var')
        tif_files = dir(fullfile(session_dir, '*.tif'));
        reference = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
        reference_avg = mean(reference, 3);
        reference_avg=(reference_avg-min(reference_avg(:)))./(max(reference_avg(:))-min(reference_avg(:)));
        figure('Name', 'Select background rectangle over the darkest region of the image')
        imshow(reference_avg)
        title('Imcrop, draw rectangle,  right click - crop for the code to continue')
        impixelinfo;
        [cropped, rectout_background] = imcrop;
    end
    start_background = tic;
    shapes_background = [round(rectout_background(4)), round(rectout_background(3)), num_frames];
    stack_background = getMemoryMappedSession('shapes', shapes_background, 'session_dir', session_dir, 'rectout', rectout_background, 'output_file', 'stack_background.dat', 'downsample', opts.downsample);
    background_signal = getBackgroundTimeseriesFromStack(stack_background);
    end_time = toc(start_background);
    fprintf('Extracting background timeseries took %f minutes \n', end_time/60)
    start_time = tic;
    stack = subtractBackgroundTimeseries2DStack(stack, background_signal);
    end_time = toc(start_time);
    fprintf('Subtracting background timeseries took %f minutes \n', end_time/60)
    
    % dFF in 2D
    start_time = tic;
    minutes_window_f0 = 1;
    if opts.downsample
        opts.fps = round(opts.fps/2);
        window_size = minutes_window_f0*60*round(opts.fps);
    else
        window_size = minutes_window_f0*60*round(opts.fps);
    end
    stack = calculateMovingFZero2DDownsampled(stack, 'window_size', window_size, 'downsample_factor', 10);
    end_time = toc(start_time);
    fprintf('dFF computation took %f minutes \n', end_time/60)
    % save dFF + image dimensions, to reshape to image space, use reshape(data, image_height, image_width, [])
    
    
    dFF = stack.Data.frames;
    save(fullfile(analysis_folder, [session_name '.mat']), 'dFF', 'image_height', 'image_width', 'num_frames', '-v7.3');
    clear dFF
end
%% calculate dFF
baseline_range = [-1.8 -0.8];
if isfield(opts, 'opto')
    visual_control = getAverageCondition2DStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 0);
    visual_opto = getAverageCondition2DStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 1);
    tactile_control = getAverageCondition2DStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 0);
    tactile_opto = getAverageCondition2DStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 1);
    visual_and_tactile_control = getAverageCondition2DStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 0);
    visual_and_tactile_opto = getAverageCondition2DStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 1);
    none_control = getAverageCondition2DStack(stack, opts, baseline_range, 'none','stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 0);
    none_opto = getAverageCondition2DStack(stack, opts, baseline_range, 'none','stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2, 'outcome', 1);
else
    visual = getAverageCondition2DStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
    tactile = getAverageCondition2DStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
    visual_and_tactile = getAverageCondition2DStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
    none = getAverageCondition2DStack(stack, opts, baseline_range, 'none','stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
end
% calculate dFF
% baseline_range = [-1.8 -0.8];
% visual = getAverageCondition2DStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0, 'timeBeforeStimOnset', 0);
% tactile = getAverageCondition2DStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0, 'timeBeforeStimOnset', 0);
% visual_and_tactile = getAverageCondition2DStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0, 'timeBeforeStimOnset', 0);
% none = getAverageCondition2DStack(stack, opts, baseline_range, 'none','stim_period_no_licks', 0, 'timeBeforeStimOnset', 0);

% compute montages and averages
% check if BW is as expected, if not - clear it up and generate new mask
% keyboard; 
if ~exist('BW', 'var')
    try
        cropped_reference = reshape(mean(stack.Data.frames, 2), image_height, image_width);
    catch
        cropped_reference = reshape(mean(stack.dFF, 2), image_height, image_width);
    end 
    fig = figure('Name', 'Brain mask ROIPOLY');
    fig.WindowState = 'maximized';
    imagesc(cropped_reference)
    daspect([1 1 1])
    clim([-0.1 0.1])
    colormap gray
    title('Draw mask oulining only cortex by adding points by clicking. When ROI complete, right click - create a mask')
    BW = roipoly;
end
%
timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6];
opts.stimStartFrame = round(opts.preStim*opts.fps);
if isfield(opts, 'opto')
    if exist('t_form', 'var')
        outline_map = imcrop(opts.outline_map, opts.rectout);
        montage_visual_control = zeros(image_height, image_width, length(timepoints)-1);
        montage_visual_opto = zeros(image_height, image_width, length(timepoints)-1);
        montage_tactile_control = zeros(image_height, image_width, length(timepoints)-1);
        montage_tactile_opto = zeros(image_height, image_width, length(timepoints)-1);
        montage_none_control = zeros(image_height, image_width, length(timepoints)-1);
        montage_none_opto = zeros(image_height, image_width, length(timepoints)-1);
        montage_vistact_control = zeros(image_height, image_width, length(timepoints)-1);
        montage_vistact_opto = zeros(image_height, image_width, length(timepoints)-1);
        for i = 1:length(timepoints)-1
            montage_visual_control(:,:, i) = reshape(mean(visual_control(:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_visual_opto(:,:, i) = reshape(mean(visual_opto(:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_tactile_control(:,:, i) = reshape(mean(tactile_control(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_tactile_opto(:,:, i) = reshape(mean(tactile_opto(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_vistact_control(:,:, i) = reshape(mean(visual_and_tactile_control(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_vistact_opto(:,:, i) = reshape(mean(visual_and_tactile_opto(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_none_control(:,:, i) = reshape(mean(none_control(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_none_opto(:,:, i) = reshape(mean(none_opto(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        end
    else
        montage_visual_control = zeros(image_width, image_height, length(timepoints)-1);
        montage_visual_opto = zeros(image_width, image_height, length(timepoints)-1);
        montage_tactile_control = zeros(image_width, image_height, length(timepoints)-1);
        montage_tactile_opto = zeros(image_width, image_height, length(timepoints)-1);
        montage_none_control = zeros(image_width, image_height, length(timepoints)-1);
        montage_none_opto = zeros(image_width, image_height, length(timepoints)-1);
        montage_vistact_control = zeros(image_width, image_height, length(timepoints)-1);
        montage_vistact_opto = zeros(image_width, image_height, length(timepoints)-1);
         for i = 1:length(timepoints)-1
            montage_visual_control(:,:, i) = rot90(reshape(mean(visual_control(:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_visual_opto(:,:, i) = rot90(reshape(mean(visual_opto(:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_tactile_control(:,:, i) = rot90(reshape(mean(tactile_control(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_tactile_opto(:,:, i) = rot90(reshape(mean(tactile_opto(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_vistact_control(:,:, i) = rot90(reshape(mean(visual_and_tactile_control(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_vistact_opto(:,:, i) = rot90(reshape(mean(visual_and_tactile_opto(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_none_control(:,:, i) = rot90(reshape(mean(none_control(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_none_opto(:,:, i) = rot90(reshape(mean(none_opto(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        end
    end
    fig = figure('Name', 'dF/F Montage');
    titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms', '550ms'};
    tt = tiledlayout(4, 2, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';
    cmap = brewermap(128, '-RdBu');
    color_limit = [-0.04, 0.04]; % explore the effect of this on the plot
    constant = length(timepoints)-1;
    
    nexttile
    montage(montage_visual_control, 'Size', [1, size(montage_visual_control, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Visual stimulus Control', 'FontSize',16);

    nexttile
    montage(montage_visual_opto, 'Size', [1, size(montage_visual_opto, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Visual stimulus Opto LP', 'FontSize',16);
    
    nexttile
    montage(montage_tactile_control, 'Size', [1, size(montage_tactile_control, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Tactile stimulus Control', 'FontSize',16);

    nexttile
    montage(montage_tactile_opto, 'Size', [1, size(montage_tactile_opto, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Tactile stimulus Opto LP', 'FontSize',16);
    
    nexttile
    montage(montage_vistact_control, 'Size', [1, size(montage_vistact_control, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Visual + Tactile Stimulus Control', 'FontSize',16);

    nexttile
    montage(montage_vistact_opto, 'Size', [1, size(montage_vistact_opto, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Visual + Tactile Stimulus Opto LP', 'FontSize',16);
    
    nexttile
    montage(montage_none_control, 'Size', [1,size(montage_none_control, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('None stimulus (gray screen) Control', 'FontSize',16);

    nexttile
    montage(montage_none_opto, 'Size', [1,size(montage_none_opto, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('None stimulus (gray screen) Opto LP', 'FontSize',16);
    
    h = axes(fig,'visible','off'); 
    c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
    colormap(c,cmap)
    caxis(h, color_limit); 
    savefigtitle = fullfile(analysis_folder, session_name, 'montage_stack_noLicks_02s-0.6s_0.5_downsampledF0');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
    
    % averages plot as well
    if exist('t_form', 'var')
        outline_map = imcrop(opts.outline_map, opts.rectout);
        avg_visual_control = reshape(mean(visual_control(:, opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_visual_opto = reshape(mean(visual_opto(:, opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_tactile_control = reshape(mean(tactile_control(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_tactile_opto = reshape(mean(tactile_opto(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_vistact_control = reshape(mean(visual_and_tactile_control(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_vistact_opto = reshape(mean(visual_and_tactile_opto(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_none_control = reshape(mean(none_control(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_none_opto = reshape(mean(none_opto(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
    else
        avg_visual_control = rot90(reshape(mean(visual_control(:, opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_visual_opto = rot90(reshape(mean(visual_opto(:, opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_tactile_control = rot90(reshape(mean(tactile_control(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_tactile_opto = rot90(reshape(mean(tactile_opto(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_vistact_control = rot90(reshape(mean(visual_and_tactile_control(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_vistact_opto = rot90(reshape(mean(visual_and_tactile_opto(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_none_control = rot90(reshape(mean(none_control(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_none_opto = rot90(reshape(mean(none_opto(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
    end
    fig = figure('Name', 'Average dFF');
    tt = tiledlayout(2, 4, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';
    cmap = brewermap(128, '-RdBu');
    color_limit = [-0.04, 0.04]; % explore the effect of this on the plot
    
    nexttile
    imagesc(avg_visual_control);
    daspect([1 1 1])
    title('Visual Control')
    clim(color_limit)
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_tactile_control)
    daspect([1 1 1])
    clim(color_limit)
    title('Tactile Control')
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_vistact_control)
    daspect([1 1 1])
    clim(color_limit)
    title('Visual+Tactile Control')
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_none_control)
    daspect([1 1 1])
    clim(color_limit)
    title('None Control')
    colormap(cmap)
    axis off

    nexttile
    imagesc(avg_visual_opto);
    daspect([1 1 1])
    title('Visual Opto LP')
    clim(color_limit)
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_tactile_opto)
    daspect([1 1 1])
    clim(color_limit)
    title('Tactile Opto LP')
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_vistact_opto)
    daspect([1 1 1])
    clim(color_limit)
    title('Visual+Tactile Opto LP')
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_none_opto)
    daspect([1 1 1])
    clim(color_limit)
    title('None Opto LP')
    colormap(cmap)
    axis off
    
    h = axes(fig,'visible','off'); 
    c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
    colormap(c,cmap)
    caxis(h, color_limit); 
    savefigtitle = fullfile(analysis_folder, session_name, 'montage_average_0.5s_downsampledF0');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
else
    if exist('t_form', 'var')
        outline_map = imcrop(opts.outline_map, opts.rectout);
        montage_visual = zeros(image_height, image_width, length(timepoints)-1);
        montage_tactile = zeros(image_height, image_width, length(timepoints)-1);
        montage_none = zeros(image_height, image_width, length(timepoints)-1);
        montage_vistact = zeros(image_height, image_width, length(timepoints)-1);
        for i = 1:length(timepoints)-1
            montage_visual(:,:, i) = reshape(mean(visual(:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_tactile(:,:, i) = reshape(mean(tactile(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_vistact(:,:, i) = reshape(mean(visual_and_tactile(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
            montage_none(:,:, i) = reshape(mean(none(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        end
    else
        montage_visual = zeros(image_width, image_height, length(timepoints)-1);
        montage_tactile = zeros(image_width, image_height, length(timepoints)-1);
        montage_none = zeros(image_width, image_height, length(timepoints)-1);
        montage_vistact = zeros(image_width, image_height, length(timepoints)-1);
         for i = 1:length(timepoints)-1
            montage_visual(:,:, i) = rot90(reshape(mean(visual(:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_tactile(:,:, i) = rot90(reshape(mean(tactile(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_vistact(:,:, i) = rot90(reshape(mean(visual_and_tactile(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
            montage_none(:,:, i) = rot90(reshape(mean(none(:,(opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        end
    end
    %
    fig = figure('Name', 'dF/F Montage');
    titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms', '550ms'};
    tt = tiledlayout(4, 1, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';
    cmap = brewermap(128, '-RdBu');
    color_limit = [-0.04, 0.04]; % explore the effect of this on the plot
    constant = length(timepoints)-1;
    
    subplot(4,1,1)
    montage(montage_visual, 'Size', [1, size(montage_visual, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Visual stimulus', 'FontSize',16);
    
    subplot(4,1,2)
    montage(montage_tactile, 'Size', [1, size(montage_tactile, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Tactile stimulus', 'FontSize',16);
    
    subplot(4,1,3)
    montage(montage_vistact, 'Size', [1, size(montage_vistact, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('Visual + Tactile Stimulus', 'FontSize',16);
    
    subplot(4,1,4)
    montage(montage_none, 'Size', [1,size(montage_none, 3)]);
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title('None stimulus (gray screen)', 'FontSize',16);
    
    h = axes(fig,'visible','off'); 
    c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
    colormap(c,cmap)
    caxis(h, color_limit); 
    savefigtitle = fullfile(analysis_folder, session_name, 'montage_stack_noLicks_02s-0.6s_0.5_downsampledF0');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
    % averages plot as well
    if exist('t_form', 'var')
        outline_map = imcrop(opts.outline_map, opts.rectout);
        avg_visual = reshape(mean(visual(:, opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_tactile = reshape(mean(tactile(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_vistact = reshape(mean(visual_and_tactile(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
        avg_none = reshape(mean(none(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*outline_map.*BW;
    else
        avg_visual = rot90(reshape(mean(visual(:, opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_tactile = rot90(reshape(mean(tactile(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_vistact = rot90(reshape(mean(visual_and_tactile(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
        avg_none = rot90(reshape(mean(none(:,opts.stimStartFrame:(opts.stimStartFrame+round(0.5*opts.fps))), 2, 'omitnan'), image_height, image_width).*BW, -1);
       
    end
    fig = figure('Name', 'Average dFF');
    tt = tiledlayout(1, 4, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';
    cmap = brewermap(128, '-RdBu');
    color_limit = [-0.04, 0.04]; % explore the effect of this on the plot
    
    nexttile
    imagesc(avg_visual);
    daspect([1 1 1])
    title('Visual')
    clim(color_limit)
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_tactile)
    daspect([1 1 1])
    clim(color_limit)
    title('Tactile')
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_vistact)
    daspect([1 1 1])
    clim(color_limit)
    title('Visual+Tactile')
    colormap(cmap)
    axis off
    
    nexttile
    imagesc(avg_none)
    daspect([1 1 1])
    clim(color_limit)
    title('None')
    colormap(cmap)
    axis off
    
    h = axes(fig,'visible','off'); 
    c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
    colormap(c,cmap)
    caxis(h, color_limit); 
    savefigtitle = fullfile(analysis_folder, session_name, 'montage_average_0.5s_downsampledF0');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
end
% ultra fast ROI extraction, hihi :)
if isfield(opts, 'registered')
    baseline_range = [-1.8 -0.8];
    start_time = tic;
    ROI_mat = getROIMatFrom2DStack(stack, opts); % trials by regions by time
    end_time = toc(start_time);
    fprintf('ROI mat computation took %f minutes \n', end_time/60)
    if isfile(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'))
        save(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF_bothHS.mat'), 'ROI_mat');
    else
        save(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF.mat'), 'ROI_mat');
    end
end
%%
tic
mask = reshape(BW, image_height*image_width, 1);
outline_map = imcrop(opts.outline_map, opts.rectout);

try
    stack.Data.frames = stack.Data.frames.*mask;
catch
    stack.dFF = stack.dFF.*mask;
end
[mean_image, std_image] = getMeanSTD2DStack(stack);
stack = zscore2DStack(stack, mean_image, std_image);
toc
%%
% simple linear regression (TO DO: implement opto condition)
% calcium parameters

if isfield(opts, 'licks')
    lick_inds = cell2mat(opts.licks);
    lick_inds = unique(round(lick_inds*opts.fps));
    licks = zeros(num_frames, 1);
    licks(lick_inds) = 1;
    licks = zscore(licks);
end

% BEHAVIOUR PREDICTORS EXTRACTED WITH FACEMAP
% for MG042 from 24/08/06, correlation between motion energy of whisker pad
% and nose is 0.92, therefore, only whiskers included in the model

facemap_predictors = true;
if facemap_predictors
    session_name_parts = split(session_name, '_');
    date = session_name_parts{1};
    a = dir(fullfile(analysis_folder, session_name, [date '*.mat']));
    try
        facemap = load(fullfile(a.folder, a.name));
    catch
        disp('ERROR: Facemap output does not seem to be in the analysis folder ...');
        disp('No behavioral predictors from face camera ...')
        facemap_predictors = false;
    end
end

if facemap_predictors
    Fs_video = 30; 
    Fs_imaging = opts.fps;   
    [p, q] = rat(Fs_imaging/Fs_video);
    
    pupil = double(facemap.pupil{1}.area);
    pupil = resample(pupil, p, q);
    pupil = pupil(1:length(licks));
    
    whiskers_analog = double(facemap.motion_1);
    whiskers_analog = resample(whiskers, p, q);
    whiskers_analog = whiskers(1:length(licks));
    whiskers = zeros(1, length(whiskers_analog));
    whiskers(find(whiskers_analog>2*std(whiskers_analog))) = 1;
    
    nose = double(facemap.motion_2);
    nose = resample(nose, p, q);
    nose = nose(1:length(licks));
end

vstim = getStimPredictorWithoutConvolution(opts, num_frames,'visual', 'normalize', true);
vtstim = getStimPredictorWithoutConvolution(opts, num_frames,'visual_and_somatosensory', 'normalize', true);
tstim = getStimPredictorWithoutConvolution(opts, num_frames, 'somatosensory', 'normalize', true);
nstim = getStimPredictorWithoutConvolution(opts, num_frames, 'none', 'normalize', true);

if isfield(opts, 'licks')
    X = [vstim, vtstim, tstim, nstim, licks];  
else
    X = [vstim, vtstim, tstim, nstim];  
end
if facemap_predictors
    X = [X,whiskers'];
end
% create lagged X version
lags = cell(1, size(X,2));
for i = 1:4
    lags{i} = -0.8:0.1:1;
end
for i = 5:size(X,2)
    lags{i} = -0.3:0.1:0.5;
end
X_lagged = createLaggedDesignMatrix(X, lags, opts.fps);
X_lagged = [X_lagged pupil'];
X_lagged = zscore(X_lagged);
X_lagged = [ones(size(X_lagged,1),1), X_lagged];
results = cell(1, image_height*image_width);
for pixel_idx = 1:(image_height * image_width)
    try
        y = stack.Data.frames(pixel_idx,:)'; % Time series for the current pixel
    catch
        y = stack.dFF(pixel_idx,:)';
    end
    if sum(y)==0 || any(isnan(y))
        continue
    end
    % Perform the regression
    results{pixel_idx} = fitrlinear(X_lagged, y, 'ObservationsIn', 'rows', 'KFold', 10, 'Learner', 'leastsquares','Regularization', 'ridge');
end






%% NMF
opts.analysis_folder = analysis_folder;
opts.session = session_name;
tic
if exist('BW', 'var')
    BW = double(BW);
    BW(BW==0) = NaN;
    BW_flat = reshape(BW, image_height*image_width, 1);
    Options = statset('UseParallel', 0);
    n_components = 20;
    try
        ind_inf = ~isfinite(stack.Data.frames);
        stack.Data.frames(ind_inf) = 0;
        stack.Data.frames(stack.Data.frames<0)=0;
        twoPerct = prctile(stack.Data.frames, 2, 'all');
    catch
        ind_inf = ~isfinite(stack.dFF);
        stack.dFF(ind_inf) = 0;
        stack.dFF(stack.dFF<0)=0;
        twoPerct = prctile(stack.dFF, 2, 'all');
    end

    
    if twoPerct < 0
        try
            stack.Data.frames = stack.Data.frames - twoPerct;
        catch
            stack.dFF = stack.dFF - twoPerct;
        end
    end
    try
        stack.Data.frames(stack.Data.frames < 0) = 0;
        stack.Data.frames(isnan(BW_flat),:)=0;
        stack.Data.frames(isnan(stack.Data.frames)) = 0;
        stack.Data.frames(isinf(stack.Data.frames)) = 0;
        [W, H, D] = nnmf(stack.Data.frames, n_components, 'options', Options);
    catch
        stack.dFF(stack.dFF < 0) = 0;
        stack.dFF(isnan(BW_flat),:)=0;
        stack.dFF(isnan(stack.dFF)) = 0;
        stack.dFF(isinf(stack.dFF)) = 0;
        [W, H, D] = nnmf(stack.dFF, n_components, 'options', Options);
    end
    nmf_time = toc;
    fprintf('NMF on full video took %.2f minutes. \n', nmf_time/60)

    fig = figure('Name', 'NMF Components top 10');
    outline_map = imcrop(opts.outline_map, opts.rectout);
    tile = tiledlayout('flow');
    tile.Padding = "compact";
    tile.TileSpacing = "tight";
    fig.WindowState = 'maximized';
    Wc=reshape(W,image_height,image_width,n_components);
    for cc = 1:n_components
        nexttile
        img_data = squeeze(Wc(:,:,cc)).*outline_map;
        h = imagesc(img_data);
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
    savefigtitle = fullfile(opts.analysis_folder, opts.session, 'nmf_components');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
end
savematname = fullfile(opts.analysis_folder, opts.session, 'NNMF_components.mat');
save(savematname, 'BW', 'W', 'H', 'D', 'n_components', 'image_height', 'image_width', 'num_frames', '-v7.3');
clear all

