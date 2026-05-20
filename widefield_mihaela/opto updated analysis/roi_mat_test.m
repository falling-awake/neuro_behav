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
%%
grand_start = tic;
networkDataPath = '//10.86.0.69/nerfceph/boninlabwip2024/data';
bkrunch2_path = 'E:/data/';
analysis_nerfceph = 'analysis';
widefieldRaw = '1photon/raw';
% '240222_MG025_rewardVisual__no_cam_MG'
% session_list = {'240907_MG041_cutWhiskers__no_cam_MG', '240906_MG041_rewardTactile__no_cam_MG', ...
%     '240905_MG041_rewardTactile__no_cam_MG', '240831_MG041__no_cam_MG', '240903_MP003_cutWhiskers__no_cam_MG', ...
%     '240902_MP003_rewardTactile__no_cam_MG', '240831_MP003_rewardTactile__no_cam_MG', '240830_MP003_rewardTactile__no_cam_MG', ...
%     '240823_MP003__no_cam_MG', '240822_MP003__no_cam_MG'};
session_list = {'240621_MG041_passive__no_cam_MG'};
analysis_folder = 'E:\data\analysis_MG';
both_hemispheres = true;
for sess_n = 1:length(session_list)
    session_name = session_list{sess_n};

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
    
    opts.N_TRIALS = sum((~cellfun(@isempty, opts.stack_idx)));
    
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    if ~isfield(opts, 'fps')
        timing = opts.trial_timing{1}.trial_end-opts.trial_timing{1}.pre_stim;
        n_frames = opts.n_frames(1);
        opts.fps = floor(n_frames/timing);
    end
    opts.fps = double(opts.fps);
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
    
  
    if isfile(fullfile(analysis_folder, session_name, [session_name '.mat']))
        matfile_path = fullfile(analysis_folder, session_name, [session_name '.mat']);
        if isfield(opts, 'registered')
            if both_hemispheres
                disp('Loading atlas both hemispheres');
                atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
            else
                disp('Loading atlas left hemisphere');
                atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_lh_resmatch.mat'));
            end
            reference = atlas.maskall;
            s = warning('error', 'images:imregcorr:weakPeakCorrelation');
       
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
            if length(size(matfile(fullfile(analysis_folder, session_name, [session_name '.mat'])), 'dFF')) == 2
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
        
        ROI_mat = getROIMatFrom2DStackContinuous(matfile_path, opts);
        save(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF_bothHS_continuous.mat'), 'ROI_mat');
    else
       continue;
    end
   
    % calculate dFF
    toc(grand_start)
    close all;
end
