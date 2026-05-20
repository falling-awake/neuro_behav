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

analysis_folder = 'E:\data\analysis_MG';
both_hemispheres = false;
%%
sessions_list = {'240816_MG037__no_cam_MG', '240819_MG037__no_cam_MG', '231220_MG024_smooth_monocular__no_cam_MG' ...
    '231213_MG022_smooth_monocular__no_cam_MG', '240726_MG042__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG' ...
    '240228_MG025_rewardVisual__no_cam_MG', '240730_MG042__no_cam_MG', '240821_MP003__no_cam_MG', ...
    '231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240125_MG024_tactile__no_cam_MG' ...
    '240129_MG024_tactile__no_cam_MG', '240806_MG042_rewardTactile__no_cam_MG', '240124_MG024_tactile__no_cam_MG'};

for s = 1:length(session_list)
    session_name = session_list{s};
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
    if ~isfield(opts, 'imaged')
        opts.imaged = ones(1, length(opts.outcome));
        for idx = 1:length(opts.outcome)
            if length(opts.stack_idx{idx}) == 0
                opts.imaged(idx) = 0;
            end
        end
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
    if ~isfield(opts, 'n_frames')
        opts.n_frames = arrayfun(@(x) numel(opts.stack_idx{x}), 1:length(opts.stack_idx));
    end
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
    end
    
    % regression parameters
    tau = 1.8; % Decay time constant for GCaMP6s (seconds)
    dt = 1/opts.fps; 
    kernel_length = 4; % Length of the kernel in seconds

    % Define the calcium response kernel
    t = 0.1:dt:kernel_length;
    gcamp = exp(-t/tau);
    gaussian_smooth = gausswin(kernel_length*opts.fps, 30);
    kernel = conv(gaussian_smooth,gcamp, 'same');
    kernel = kernel / sum(kernel); % Normalize kernel

    if isfield(opts, 'licks')
        lick_inds = cell2mat(opts.licks);
        lick_inds = unique(round(lick_inds*opts.fps));
        licks = zeros(num_frames, 1);
        licks(lick_inds) = 1;
        licks_conv = conv(licks, kernel, 'same');
    end
    
    facemap_predictors = false;
    if isfile(fullfile(analysis_folder, session_name, 'movement_data_synched_resampled_merged.csv'))
        facemap = readtable(fullfile(analysis_folder, session_name, 'movement_data_synched_resampled_merged.csv')); 
        facemap_predictors = true;
    end
    
    if facemap_predictors
        pupil = facemap.pupil_area;
        pupil = pupil(1:length(licks_conv));
        pupil_conv = conv(pupil, gaussian_smooth/sum(gaussian_smooth), 'same');
        pupil_conv = zscore(pupil_conv);

        whiskers = facemap.whiskers_motion_abs;
        whiskers = whiskers(1:length(licks_conv));
        whiskers_conv = conv(whiskers, gaussian_smooth/sum(gaussian_smooth), 'same');
        whiskers_conv = zscore(whiskers_conv);
    end

    vstim_conv = getStimPredictor(opts, num_frames, kernel, 'visual');
    vtstim_conv = getStimPredictor(opts, num_frames, kernel, 'visual_and_somatosensory');
    tstim_conv = getStimPredictor(opts, num_frames, kernel, 'somatosensory');
    nstim_conv = getStimPredictor(opts, num_frames, kernel, 'none');

    if isfield(opts, 'licks')
        X = [ones(num_frames, 1), licks_conv, vstim_conv, vtstim_conv, tstim_conv, nstim_conv];  
    else
        X = [ones(num_frames, 1), vstim_conv, vtstim_conv, tstim_conv, nstim_conv];  
    end
    if facemap_predictors
        X = [X,pupil_conv',nose_conv'];
    end

    regression_coefficients = zeros(size(X,2), image_height * image_width);
    regression_CI = zeros(size(X,2), 2, image_height * image_width);
    regression_stats = zeros(image_height*image_width, 4, 'single');
    residuals = nan(image_height*image_width, num_frames, 'single');

    tic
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
        [b, bint, r, rCI, stats] = regress(y, X);
        regression_coefficients(:, pixel_idx) = b; % Store the coefficients
        regression_CI(:,:, pixel_idx) = bint;
        regression_stats(pixel_idx, :) = stats;
        residuals(pixel_idx, :) = single(r');
    end
    tregress = toc;
    fprintf('Regression on full data in image space took %f minutes \n', tregress/60);

    regress_coeff = reshape(regression_coefficients, [],image_height, image_width);
    n_predictors = size(X,2);
    n_rows = ceil((n_predictors+2)/4);
    fig = figure('Name', 'Regression');
    tt = tiledlayout(n_rows, 4, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';

    if isfield(opts, 'opto')
        if isfield(opts, 'licks')
            predictors_titles = {'Intercept', 'Licks', 'Visual Control', 'Visual Opto', 'Visual+Tactile Control', 'Visual+Tactile Opto', 'Tactile Control', 'Tactile Opto', 'None Control', 'None Opto'};
        else
           predictors_titles = {'Intercept', 'Visual Control', 'Visual Opto', 'Visual+Tactile Control', 'Visual+Tactile Opto', 'Tactile Control', 'Tactile Opto', 'None Control', 'None Opto'};
        end

    else
        if isfield(opts, 'licks')
            predictors_titles = {'Intercept', 'Licks', 'Visual', 'Visual+Tactile', 'Tactile', 'None'};
        else
            predictors_titles = {'Intercept', 'Visual', 'Visual+Tactile', 'Tactile', 'None'};
        end
    end

    if facemap_predictors
        predictors_titles = [predictors_titles, {'Pupil area', 'Nose motion'}];
    end

    for i = 1:length(predictors_titles)
        nexttile
        if exist('t_form', 'var')
           imagesc(squeeze(regress_coeff(i, :, :)).*outline_map);
        else
           imagesc(rot90(squeeze(regress_coeff(i, :, :)),-1));
        end
        axis off
        colorbar;
        daspect([1 1 1])
        climits = get(gca, 'CLim');
        cl = max(abs(climits));
        set(gca, 'CLim', [-cl cl]);
        title(predictors_titles{i})
    end

    nexttile
    variance_explained = reshape(squeeze(regression_stats(:,1)), image_height, image_width)*100;
    if exist('t_form', 'var')
        imagesc(variance_explained.*outline_map);
    else
        imagesc(rot90(variance_explained, -1));
    end
    daspect([1 1 1])
    axis off
    title('Total Variance explained')
    colorbar

    nexttile
    plot(kernel)
    title('Kernel shape')
    colormap(brewermap(128, '-RdBu'))

    savefigtitle = fullfile(analysis_folder, session_name, 'linear_regression_coefficients_standardized_extended_v2');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
    % save(fullfile(analysis_folder, session_name, 'linear_regression_standardized_extended_v2.mat'), 'regression_coefficients','regression_stats', 'residuals', 'image_height', 'image_width', 'BW', 'num_frames','X', 'stats', 'kernel', '-v7.3');
    clear residuals
    
end
    