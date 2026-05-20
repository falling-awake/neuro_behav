visual_sessions = {'240430_YA021_rewardVisual_opto_session2__no_cam_MG', ...
    '240502_YA021_rewardVisual_opto__no_cam_MG', '240503_YA021_rewardVisual_opto__no_cam_MG'}; % run for 240228
% visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG', '240220_MG025_rewardVisual__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};

tactile_sessions = {'240515_YA021_rewardTactile_opto__no_cam_MG', '240516_YA021_rewardTactile_opto__no_cam_MG', ...
    '240517_YA021_rewardTactile_opto__no_cam_MG'};
%tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240430_YA021_rewardVisual_opto_session2__no_cam_MG', 'registered_map.mat')).region_acronyms;
n_regions = length(region_acronyms); % all
n_permutations = 1000;

% AUC_ROI_permuted: sessions X n_permutations X n_conditions X n_regions
% conditions: Visual + Tactile vs Tactile; Visual + Tactile vs Visual;
% Visual + Tactile vs None; Tactile vs None; Visual vs None

% both contexts: runs in about 20-25 min
analysis_folder = 'E:\data\analysis';
tic
[AUC_ROI_permuted_tactile, AUC_ROI_tactile] = runPermutationOpto(analysis_folder, tactile_sessions, n_permutations, n_regions);
[AUC_ROI_permuted_visual, AUC_ROI_visual] = runPermutationOpto(analysis_folder, visual_sessions, n_permutations, n_regions);
toc
%%
[AUC_ROI_permuted_tactile2, AUC_ROI_tactile2] = runPermutationOpto(analysis_folder, tactile_sessions, n_permutations, n_regions);

%%
% most basic p-value calculation
p_values_visual = zeros(length(visual_sessions), 10,n_regions);
p_values_tactile = zeros(length(tactile_sessions), 10, n_regions);
z_visual = zeros(length(visual_sessions), 10,n_regions);
z_tactile = zeros(length(tactile_sessions), 10,n_regions);

for session_i = 1:length(visual_sessions)
    for condition_i = 1:10
        for roi_i = 1:n_regions
            permutation_auc = squeeze(AUC_ROI_permuted_visual(session_i, :, condition_i, roi_i));
            observed_auc = AUC_ROI_visual(session_i, condition_i, roi_i);
            p_values_visual(session_i, condition_i, roi_i) = (sum(abs(permutation_auc - mean(permutation_auc)) >= abs(observed_auc - mean(permutation_auc))) + 1) / (n_permutations + 1);
            z_visual(session_i, condition_i, roi_i) = (observed_auc - mean(permutation_auc))./std(permutation_auc);
        end
    end    
end

for session_i = 1:length(tactile_sessions)
    for condition_i = 1:10
        for roi_i = 1:n_regions
            permutation_auc = squeeze(AUC_ROI_permuted_tactile(session_i, :, condition_i, roi_i));
            observed_auc = AUC_ROI_tactile(session_i, condition_i, roi_i);
            p_values_tactile(session_i, condition_i, roi_i) = (sum(abs(permutation_auc - mean(permutation_auc)) >= abs(observed_auc - mean(permutation_auc))) + 1) / (n_permutations + 1);
            z_tactile(session_i, condition_i, roi_i) = (observed_auc - mean(permutation_auc))./std(permutation_auc);

        end
    end    
end
% FDR p-value correction (Benjamini-Hochberg)
[n_sessions, n_conditions, n_regions] = size(p_values_visual);
adjusted_p_visual = zeros(size(p_values_visual));
adjusted_p_tactile = zeros(size(p_values_tactile));

for session_i = 1:length(visual_sessions)
    p_val_session = reshape(squeeze(p_values_visual(session_i, :, :)), 1, []);
    ranks_session = tiedrank(p_val_session);
    adjustment = p_val_session*length(p_val_session)./ranks_session;
    adjusted_p_visual(session_i, :, :) = reshape(arrayfun(@(i) min(1, min(adjustment(ranks_session >= ranks_session(i)))), 1:length(p_val_session)), [n_conditions, n_regions]);
end

for session_i = 1:length(tactile_sessions)
    p_val_session = reshape(squeeze(p_values_tactile(session_i, :, :)), 1, []);
    ranks_session = tiedrank(p_val_session);
    adjustment = p_val_session*length(p_val_session)./ranks_session;
    adjusted_p_tactile(session_i, :, :) = reshape(arrayfun(@(i) min(1, min(adjustment(ranks_session >= ranks_session(i)))), 1:length(p_val_session)), [n_conditions, n_regions]);
end
%%  another table attempt
conditions = {'vistact_vs_tact', 'vistact_vs_vis', 'vistact_vs_none', 'vis_vs_none', 'tact_vs_none', 'vistact_vs_tact', 'vistact_vs_vis', 'vistact_vs_none', 'vis_vs_none', 'tact_vs_none'}';
opto = {'control', 'control', 'control', 'control', 'control', 'opto', 'opto', 'opto', 'opto', 'opto'}';
% mouse_id_visual = {'MG022', 'MG022', 'MG022', 'MG024', 'MG024', 'MG024'};
mouse_id_visual = {'YA021', 'YA021', 'YA021'};
mouse_id_tactile = {'YA021', 'YA021', 'YA021'};
AUC_vis = AUC_ROI_visual(:);
p_vis = adjusted_p_visual(:);
z_vis = z_visual(:);
ROIs_vis = cell(size(AUC_ROI_visual));
mice_vis = cell(size(AUC_ROI_visual));
conditions_vis = cell(size(AUC_ROI_visual));
opto_vis = cell(size(AUC_ROI_visual));
for col_i = 1:size(AUC_ROI_visual, 1)
    ROIs_vis(col_i, :,:) = repmat(region_acronyms, 10,1);
    conditions_vis(col_i, :,:) = repmat(conditions, 1, length(region_acronyms));
    opto_vis(col_i, :,:) = repmat(opto, 1, length(region_acronyms));
end
for i = 1:size(AUC_ROI_visual, 2)
    mice_vis(:,i,:) = repmat(mouse_id_visual', [1, length(region_acronyms)]);
end
ROIs_vis = categorical(ROIs_vis(:));
conditions_vis = categorical(conditions_vis(:));
opto_vis = categorical(opto_vis(:));
mice_vis = categorical(mice_vis(:));
context_vis = categorical(repmat({'attend_visual'}, length(ROIs_vis), 1));
AUC_visual = table(AUC_vis, p_vis, z_vis, conditions_vis, opto_vis, context_vis, ROIs_vis, mice_vis, 'VariableNames', {'AUC' 'p_value' 'z_score' 'Condition' 'Opto' 'Context' 'ROI' 'Mouse_ID'});

AUC_tact = AUC_ROI_tactile(:);
p_tact = adjusted_p_tactile(:);
z_tact = z_tactile(:);
ROIs_tact = cell(size(AUC_ROI_tactile));
mice_tact = cell(size(AUC_ROI_tactile));
conditions_tact = cell(size(AUC_ROI_tactile));
opto_tact = cell(size(AUC_ROI_tactile));
for col_i = 1:size(AUC_ROI_tactile, 1)
    ROIs_tact(col_i, :,:) = repmat(region_acronyms, 10,1);
    conditions_tact(col_i, :,:) = repmat(conditions, 1, length(region_acronyms));
    opto_tact(col_i, :,:) = repmat(opto, 1, length(region_acronyms));
end
for i = 1:size(AUC_ROI_tactile, 2)
    mice_tact(:,i,:) = repmat(mouse_id_tactile', [1, length(region_acronyms)]);
end
ROIs_tact = categorical(ROIs_tact(:));
conditions_tact = categorical(conditions_tact(:));
opto_tact = categorical(opto_tact(:));
mice_tact = categorical(mice_tact(:));
context_tact = categorical(repmat({'attend_tactile'}, length(ROIs_tact), 1));
AUC_tactile = table(AUC_tact, p_tact,z_tact, conditions_tact, opto_tact, context_tact, ROIs_tact, mice_tact, 'VariableNames', {'AUC' 'p_value' 'z_score' 'Condition' 'Opto' 'Context' 'ROI' 'Mouse_ID'});

AUC_data = [AUC_visual; AUC_tactile];
%% plot permutation condition
% for selected ROIs (ROI_interest) plot histogram of permuted results and a
% red dot (observed AUC) per session for all sessions in the list of
% context sessions.
ROI_interest = {'VISp', 'VISam', 'VISpm', 'VISal', 'VISrl', 'VISa', 'VISl', 'SSp-bfd', 'SSs'};
plotPermutationConditionOpto(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 1, 'visual')
plotPermutationConditionOpto(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 2, 'visual')
plotPermutationConditionOpto(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 3, 'visual')
plotPermutationConditionOpto(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 4, 'visual')
plotPermutationConditionOpto(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 5, 'visual')

plotPermutationConditionOpto(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 1, 'tactile')
plotPermutationConditionOpto(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 2, 'tactile')
plotPermutationConditionOpto(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 3, 'tactile')
plotPermutationConditionOpto(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 4, 'tactile')
plotPermutationConditionOpto(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 5, 'tactile')

%% exclude ROIs from plotting
ROIs_exclude = {'FRP', 'PL', 'VISC', 'MOB', 'ACAd', 'AUDv', 'AUDpo','AUDd', 'SSs', 'TEa', 'VISpl', 'SSp-m', 'SSp-n', 'SSp-tr', 'VISpor'};
inds_exclude = zeros(1, length(ROIs_exclude));
for i = 1:length(inds_exclude)
    inds_exclude(i) = find(strcmp(region_acronyms, ROIs_exclude{i}));
end
ROIs_inds = setxor(1:length(region_acronyms), inds_exclude);
rois_to_keep = region_acronyms(ROIs_inds);
% filter per for conidtion to plot 
fig = figure('Name', 'Visual vs None Tactile Context');
fig.WindowState = 'maximized';
layout = tiledlayout(1,2);
filter_condition = (AUC_data.Condition == 'tact_vs_none') & (ismember(AUC_data.ROI, rois_to_keep) & (AUC_data.Context == 'attend_tactile'));
AUC_plot = AUC_data(filter_condition, :);
grpandplot(AUC_plot,"z_score",yTitle='z_score',xFactor="ROI",cFactor="Mouse_ID",tFactor="Opto", showBox = true, showXLine = true, parent = layout);
% axesHandles = findobj(fig, 'Type', 'axes');
% for i = 1:length(axesHandles)
%     axes(axesHandles(i));
%     yline(0.05)
% end
% set(axesHandles, 'YLim', [0, 0.1]);


%% model
% formula = 'AUC ~ 1 + Condition * Context * ROI + (ROI|Mouse_ID)';
formula = 'AUC ~ 1 + Condition + Context + ROI + (ROI|Mouse_ID)';
lme = fitlme(AUC_data, formula);
%%
formula2 = 'AUC ~ 1 + ((Condition + Context + ROI)|Mouse_ID)';
lme2 = fitlme(AUC_data, formula2);
%%
[AUC_ROI_permuted_visual2, AUC_ROI_visual2] = runPermutation(analysis_folder, visual_sessions, n_permutations, n_regions);


%%
% pools data from two conditions together and shuffles the trial
% identities. 
function [condition1_dff, condition2_dff] = permute_condition_dff(condition1_dff_original, condition2_dff_original)
    n_trials = min([size(condition1_dff_original, 1), size(condition2_dff_original,1)]);
    pooled_data = [condition1_dff_original(1:n_trials,:,:); condition2_dff_original(1:n_trials, :, :)];
    random_inds = randperm(2*n_trials);
    condition1_dff = pooled_data(random_inds(1:n_trials), :, :);
    condition2_dff = pooled_data(random_inds(n_trials+1:end), :, :);
end

% relies on custom assumptions:
% for the list of sessions, goes in corresponding analysis folder, loads
% pre-aligned trials data, atlas aligned image and ROI timecourses,
% extracts relevant conditions for AUC. 
% result: AUC_ROI_permuted: n_sessions X n_permutations X n_AUCs X n_ROIs
% result: AUC_ROI: n_sessions X n_AUCs X n_ROIs (observed AUC results)
function [AUC_ROI_permuted, AUC_ROI] = runPermutationOpto(analysis_folder, tactile_sessions, n_permutations, n_regions)
    AUC_ROI = zeros(length(tactile_sessions),10, n_regions);
    AUC_ROI_permuted = zeros(length(tactile_sessions), n_permutations, 10, n_regions);

    for session_i = 1:length(tactile_sessions)
        session_name = tactile_sessions{session_i};
        path_to_dataframe = fullfile(analysis_folder, session_name);
        opts = load(fullfile(path_to_dataframe, '\behaviour_imaging_synched.mat'));
        temp = split(path_to_dataframe, '\');
        opts.analysis_folder = join([temp{1} '\' temp{2} '\' temp{3} '\']);
        opts.session = [temp{end}];
        clear temp
        opts.N_TRIALS = length(opts.stimulus);
        opts.trials = cell(1, opts.N_TRIALS);
        opts.imgSize = [512,512];
        opts = getPreStim(opts);
        opts = getStimDuration(opts);
        opts = getActiveTrials(opts, 20); % window_size = 20
        if contains(path_to_dataframe, '231114')
            opts.activeTrials = ones(1, opts.N_TRIALS);
            for i = 1:length(opts.stack_idx)
                temp = opts.stack_idx{i};
                temp = floor(temp/2);
                temp = unique(temp);
                opts.stack_idx{i} = temp;
            end
            opts.fps = double(25);
        end
        try
            opts.fps = double(opts.fps);
        catch
            opts.fps = double(25);
        end
        opts.stimStartFrame = round(opts.preStim*opts.fps);
        if any(strcmp(opts.stimulus, 'visual') & strcmp(opts.outcome, 'H'))  opts.context = 'visual'; else opts.context = 'tactile'; end
        for k = 1:opts.N_TRIALS
            opts.trials{k} = ['Trial_' int2str(k) '.mat'];
        end
        try
            a = load(fullfile(path_to_dataframe, '\registered_map.mat'));
            opts.registered = a.registered;
            opts.region_acronyms = a.region_acronyms;
            clear a
            outline = opts.registered;
            outline(find(opts.registered)) = 1;
            opts.outline = outline;
            clear outline
            outline_map = round(diff(opts.registered),1);
            outline_map2 = outline_map;
            inds = find(outline_map);
            inds_zero = find(outline_map == 0);
            outline_map2(inds) = 0;
            outline_map2(inds_zero) = 1;
            outline_map2(512,512) = 1;
            opts.outline_map = outline_map2;
            clear inds inds_zero outline_map outline_map2
        catch
            warning('Registered map is missing');
        end
    
        try
            ROI_mat = load(fullfile(opts.analysis_folder, opts.session, 'ROI_mat.mat'));
        %     ROI_mat = load((fullfile(opts.analysis_folder, opts.session, 'ROI_mat_globalDFF.mat')));
            field = fieldnames(ROI_mat);
            ROI_mat = ROI_mat.(field{1});
            ROI_mat_dFF = zeros(size(ROI_mat));
            baseline_range = [-1.8 -0.8];
            baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
        %     for trial_i = 1:size(ROI_mat, 1)
        %         for roi_i = 1:size(ROI_mat, 2)
        %             trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        %             f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        %             ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0);
        %         end
        %     end
            for trial_i = 1:size(ROI_mat, 1)
                for roi_i = 1:size(ROI_mat, 2)
                    trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                    f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
                    ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
                end
            end
        catch
            error('No ROI mat found!');
        end
        if strcmp(opts.session, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
            opts = cutSession(opts, 450);
            ROI_mat_dFF = ROI_mat_dFF(1:450, :, :);
        end
        if strcmp(opts.session, '240124_MG024_tactile__no_cam_MG')
            opts = cutSession(opts, 300);
            ROI_mat_dFF = ROI_mat_dFF(1:300, :, :);
        end
        if strcmp(opts.session, '240125_MG024_tactile__no_cam_MG')
            opts = cutSession(opts, 350);
            ROI_mat_dFF = ROI_mat_dFF(1:350, :, :);
        end
        if strcmp(opts.session, '240126_MG024_tactile__no_cam_MG')
            opts = cutSession(opts, 300);
            ROI_mat_dFF = ROI_mat_dFF(1:300, :, :);
        end
    
        timeFromStimOnset = 0.5;
        timeBeforeStimOnset = 0;
        if ~contains(path_to_dataframe, 'Passive')
            try
                licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + timeFromStimOnset)), 1:length(opts.licks));
            catch
                licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.sending_stim-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.sending_stim + timeFromStimOnset)), 1:length(opts.licks));
            end
            nolick_trials = licks_stim == 0;
        else
            nolick_trials = ones(1, opts.N_TRIALS);
        end
    
        imaged_nolick = intersect(find(opts.imaged), find(nolick_trials));
        nolick_active = intersect(imaged_nolick, find(opts.activeTrials));
        vistact_inds = intersect(find(strcmp(opts.stimulus, 'visual_and_somatosensory')), nolick_active);
        vistact_inds_opto = intersect(vistact_inds, find(opts.opto == 1));
        vistact_inds_control = intersect(vistact_inds, find(opts.opto == 0));
        
        vis_inds = intersect(find(strcmp(opts.stimulus, 'visual')), nolick_active);
        vis_inds_opto = intersect(vis_inds, find(opts.opto == 1));
        vis_inds_control = intersect(vis_inds, find(opts.opto == 0));
        
        tact_inds = intersect(find(strcmp(opts.stimulus, 'somatosensory')), nolick_active);
        tact_inds_opto = intersect(tact_inds, find(opts.opto == 1));
        tact_inds_control = intersect(tact_inds, find(opts.opto == 0));

        none_inds = intersect(find(strcmp(opts.stimulus, 'none')), nolick_active);
        none_inds_opto = intersect(none_inds, find(opts.opto == 1));
        none_inds_control = intersect(none_inds, find(opts.opto == 0));
        
        ROI_selection = opts.region_acronyms;
        fprintf('Permutation start \n');
        tic;
        for roi = 1:length(ROI_selection)
            try
                vistact_dff_control = ROI_mat_dFF(vistact_inds_control, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                vis_dff_control = ROI_mat_dFF(vis_inds_control, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                none_dff_control = ROI_mat_dFF(none_inds_control, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                tact_dff_control = ROI_mat_dFF(tact_inds_control, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                
                vistact_dff_opto = ROI_mat_dFF(vistact_inds_opto, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                vis_dff_opto = ROI_mat_dFF(vis_inds_opto, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                none_dff_opto = ROI_mat_dFF(none_inds_opto, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                tact_dff_opto = ROI_mat_dFF(tact_inds_opto, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));


                AUC_ROI(session_i,1, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, tact_dff_control, vistact_dff_control);
                AUC_ROI(session_i,2, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, vis_dff_control, vistact_dff_control);
                AUC_ROI(session_i,3, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff_control, vistact_dff_control);
                AUC_ROI(session_i,4, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff_control, vis_dff_control);
                AUC_ROI(session_i,5, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff_control, tact_dff_control);

                AUC_ROI(session_i,6, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, tact_dff_opto, vistact_dff_opto);
                AUC_ROI(session_i,7, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, vis_dff_opto, vistact_dff_opto);
                AUC_ROI(session_i,8, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff_opto, vistact_dff_opto);
                AUC_ROI(session_i,9, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff_opto, vis_dff_opto);
                AUC_ROI(session_i,10, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff_opto, tact_dff_opto);
                for permutation_i = 1:n_permutations
                    [condition1_dff, condition2_dff] = permute_condition_dff(tact_dff_control, vistact_dff_control);
                    AUC_ROI_permuted(session_i, permutation_i, 1, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(vis_dff_control, vistact_dff_control);
                    AUC_ROI_permuted(session_i, permutation_i, 2, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff_control, vistact_dff_control);
                    AUC_ROI_permuted(session_i, permutation_i, 3, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff_control, vis_dff_control);
                    AUC_ROI_permuted(session_i, permutation_i, 4, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff_control, tact_dff_control);
                    AUC_ROI_permuted(session_i, permutation_i, 5, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);

                    [condition1_dff, condition2_dff] = permute_condition_dff(tact_dff_opto, vistact_dff_opto);
                    AUC_ROI_permuted(session_i, permutation_i, 6, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(vis_dff_opto, vistact_dff_opto);
                    AUC_ROI_permuted(session_i, permutation_i, 7, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff_opto, vistact_dff_opto);
                    AUC_ROI_permuted(session_i, permutation_i, 8, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff_opto, vis_dff_opto);
                    AUC_ROI_permuted(session_i, permutation_i, 9, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff_opto, tact_dff_opto);
                    AUC_ROI_permuted(session_i, permutation_i, 10, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                end
            catch
                continue
            end
        end
        t = toc;
        fprintf('Computation for session %s took %f minutes \n', tactile_sessions{session_i}, t/60);
    end
end

% for selected ROIs, plots the results of permutation (each row is a
% session). Results are plotted as histogram of the distribution of
% permutation AUC results and a red dot indicating the observed value.
% Histograms are plotted with constand bin width parameter, and axis limits
% are the same for all plots. One figure per one AUC condition (e.g., V+S
% vs S; etc.)
function plotPermutationConditionOpto(AUC_ROI_permuted, AUC_ROI, ROI_interest, region_acronyms, tactile_sessions, condition_number, context)
    inds = zeros(1, length(ROI_interest));
    for i = 1:length(ROI_interest)
        inds(i) = find(strcmp(region_acronyms, ROI_interest{i}));
    end
    
    auc_perm = squeeze(AUC_ROI_permuted(:,:,condition_number,inds));
    observed = squeeze(AUC_ROI(:,condition_number,inds));
    if condition_number == 1
        condition_title = 'Visual+Tactile vs Tactile';
    elseif condition_number == 2
        condition_title = 'Visual+Tactile vs Visual';
    elseif condition_number == 3
        condition_title = 'Visual+Tactile vs None';
    elseif condition_number == 4
        condition_title = 'Visual vs None';
    elseif condition_number == 5
        condition_title = 'Tactile vs None';
    elseif condition_number == 6
        condition_title = 'Visual+Tactile vs Tactile Opto';
    elseif condition_number == 7
        condition_title = 'Visual+Tactile vs Visual Opto';
    elseif condition_number == 8
        condition_title = 'Visual+Tactile vs None Opto';
    elseif condition_number == 9
        condition_title = 'Visual vs None Opto';
    elseif condition_number == 10
        condition_title = 'Tactile vs None Opto';
    end

    fig = figure('Name', ['AUC permutation test for condition ', condition_title, ', context: ', context]);
    titletext = ['AUC permutation test: ', condition_title, '; context: ', context];
    fig.WindowState = 'maximized';
    tiledlayout(length(tactile_sessions),length(inds)+1,'TileSpacing', 'tight', 'Padding', 'tight');
    plot_number = 1;
    for session_i = 1:length(tactile_sessions)
        for i = 1:length(inds)+1
            nexttile;
            if mod(plot_number, 10) == 1
                name = split(tactile_sessions{session_i}, '_');
                textdisplay = [name{1}, ' ', name{2}];
                text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');
                axis off
            else
                histogram(squeeze(auc_perm(session_i, :, i-1)), 'BinWidth', 0.002,'Normalization', 'probability');
                hold on
                plot(squeeze(observed(session_i, i-1)),0, 'Marker', 'o', 'MarkerFaceColor', 'r', 'MarkerSize', 6)
                axis off
                title(ROI_interest{i-1});
            end
            plot_number = plot_number + 1;
        end
    end
    sgtitle(titletext);
    
    axes = findall(fig,'type','axes');
    xlims = nan(length(axes)-length(tactile_sessions), 2);
    ylims = nan(length(axes)-length(tactile_sessions), 2);
    count = 1;
    for i = 1:length(axes)
        if sum(axes(i).XLim == axes(i).YLim)==2
            continue
        else
            xlims(count, :) = axes(i).XLim;
            ylims(count, :) = axes(i).YLim;
            count = count + 1;
        end
    end
    xlims = [min(xlims(:)), max(xlims(:))];
    ylims = [min(ylims(:)), max(ylims(:))];
    set(axes, 'XLim', xlims);
    set(axes, 'YLim', ylims);
end