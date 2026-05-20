visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231213_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG'};
passive_sessions = {'231102_MG022_2x_Passive__no_cam_MG', '231102_MG024_2x_Passive__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240201_MG024_tactile__no_cam_MG', 'registered_map.mat')).region_acronyms;
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp', 'RSPv', 'RSPd'};
% ROIs_interest = region_acronyms;
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), region_acronyms, 'UniformOutput', true));

opts_visual = cell(1, length(visual_sessions));
opts_tactile = cell(1, length(tactile_sessions));

AUC_vs_hit_s_fa = nan(length(visual_sessions), length(region_acronyms));
AUC_vs_hit_v_hit = nan(length(visual_sessions), length(region_acronyms));
AUC_v_hit_none_fa = nan(length(visual_sessions), length(region_acronyms));
AUC_vs_hit_vs_none_fa_visual = nan(length(visual_sessions), length(region_acronyms));
% load selected visual sessions and compute dFF
for vis_session_i = 1:length(visual_sessions)
    opts_visual{vis_session_i} = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, '\behaviour_imaging_synched.mat'));
    opts_visual{vis_session_i}.N_TRIALS = length(opts_visual{vis_session_i}.stimulus);
    opts_visual{vis_session_i}.trials = cell(1, opts_visual{vis_session_i}.N_TRIALS);
    opts_visual{vis_session_i}.imgSize = [512,512];
    opts_visual{vis_session_i} = getPreStim(opts_visual{vis_session_i});
    opts_visual{vis_session_i} = getStimDuration(opts_visual{vis_session_i});
    opts_visual{vis_session_i} = getActiveTrials(opts_visual{vis_session_i}, 20); % window_size = 20
    opts_visual{vis_session_i}.region_acronyms = region_acronyms;
    try
        opts_visual{vis_session_i}.fps = double(opts_visual{vis_session_i}.fps);
    catch
        opts_visual{vis_session_i}.fps = double(25);
    end
    opts_visual{vis_session_i}.stimStartFrame = round(opts_visual{vis_session_i}.preStim*opts_visual{vis_session_i}.fps);
    try
        ROI_mat = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
        baseline_range = [-1.8 -0.8];
        baseline_inds = round(double((opts_visual{vis_session_i}.preStim+baseline_range)).*double(opts_visual{vis_session_i}.fps));
        ROI_mat_dFF = zeros(size(ROI_mat));
        for trial_i = 1:size(ROI_mat, 1)
            for roi_i = 1:size(ROI_mat, 2)
                trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
%                 ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0);
                ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
            end
        end
%         ROI_mat_visual{vis_session_i} = ROI_mat_dFF;
    stimulus = 'visual_and_somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts_visual{vis_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_visual{vis_session_i}.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;

    stimulus = 'visual';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts_visual{vis_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_visual{vis_session_i}.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'somatosensory';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts_visual{vis_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_visual{vis_session_i}.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts_visual{vis_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_visual{vis_session_i}.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    
    outcome = 'FA';
    condition5_inds = logical(strcmp(opts_visual{vis_session_i}.outcome, outcome));
    
    outcome = 'H';
    condition6_inds = logical(strcmp(opts_visual{vis_session_i}.outcome, outcome));
    
    
    condition1_dff = ROI_mat_dFF(condition1_inds, :, :); % vs hit
    condition2_dff = ROI_mat_dFF(condition2_inds, :, :); % v hit
    condition3_dff = ROI_mat_dFF(condition3_inds, :, :); % s fa
    condition4_dff = ROI_mat_dFF(condition4_inds, :, :); % none fa
    condition5_dff = ROI_mat_dFF(condition5_inds, :, :); % fa
    condition6_dff = ROI_mat_dFF(condition6_inds, :, :); % hit
    for roi = 1:length(region_acronyms)
        try
            AUC_vs_hit_v_hit(vis_session_i, roi) = AUC_ROI_dFF_v2(opts_visual{vis_session_i}, region_acronyms{roi}, condition1_dff, condition2_dff);
            AUC_vs_hit_s_fa(vis_session_i, roi) = AUC_ROI_dFF_v2(opts_visual{vis_session_i}, region_acronyms{roi}, condition1_dff, condition3_dff);
            AUC_v_hit_none_fa(vis_session_i, roi) = AUC_ROI_dFF_v2(opts_visual{vis_session_i}, region_acronyms{roi}, condition2_dff, condition4_dff);
            AUC_vs_hit_vs_none_fa_visual(vis_session_i, roi) = AUC_ROI_dFF_v2(opts_visual{vis_session_i}, region_acronyms{roi}, condition1_dff, condition4_dff);
        catch
            continue
        end
    end    
    catch
        fprintf('No data for session %s\n', visual_sessions{vis_session_i});
        continue
    end
end
%% tactile
AUC_vs_hit_s_hit = nan(length(tactile_sessions), length(region_acronyms));
AUC_vs_hit_v_fa = nan(length(tactile_sessions), length(region_acronyms));
AUC_s_hit_none_fa = nan(length(tactile_sessions), length(region_acronyms));
AUC_vs_hit_vs_none_fa_tactile = nan(length(tactile_sessions), length(region_acronyms));
% load selected visual sessions and compute dFF
for tact_session_i = 1:length(tactile_sessions)
    opts_tactile{tact_session_i} = load(fullfile(analysis_folder, tactile_sessions{tact_session_i}, '\behaviour_imaging_synched.mat'));
    opts_tactile{tact_session_i}.N_TRIALS = length(opts_tactile{tact_session_i}.stimulus);
    opts_tactile{tact_session_i}.trials = cell(1, opts_tactile{tact_session_i}.N_TRIALS);
    opts_tactile{tact_session_i}.imgSize = [512,512];
    opts_tactile{tact_session_i} = getPreStim(opts_tactile{tact_session_i});
    opts_tactile{tact_session_i} = getStimDuration(opts_tactile{tact_session_i});
    opts_tactile{tact_session_i} = getActiveTrials(opts_tactile{tact_session_i}, 20); % window_size = 20
    opts_tactile{tact_session_i}.region_acronyms = region_acronyms;
    try
        opts_tactile{tact_session_i}.fps = double(opts_tactile{tact_session_i}.fps);
    catch
        opts_tactile{tact_session_i}.fps = double(25);
    end
    opts_tactile{tact_session_i}.stimStartFrame = round(opts_tactile{tact_session_i}.preStim*opts_tactile{tact_session_i}.fps);
    if strcmp(tactile_sessions{tact_session_i}, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 450);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240124_MG024_tactile__no_cam_MG')
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 300);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240125_MG024_tactile__no_cam_MG')
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 350);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240126_MG024_tactile__no_cam_MG')
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 300);
    end

    try
        ROI_mat = load(fullfile(analysis_folder, tactile_sessions{tact_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
        if strcmp(tactile_sessions{tact_session_i}, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
            ROI_mat = ROI_mat(1:450,:,:);
        end
        if strcmp(tactile_sessions{tact_session_i}, '240124_MG024_tactile__no_cam_MG')
            ROI_mat = ROI_mat(1:300, :, :);
        end
        if strcmp(tactile_sessions{tact_session_i}, '240125_MG024_tactile__no_cam_MG')
            ROI_mat = ROI_mat(1:350, :, :);
        end
        if strcmp(tactile_sessions{tact_session_i}, '240126_MG024_tactile__no_cam_MG')
            ROI_mat = ROI_mat(1:300, :, :);
        end
        baseline_range = [-1.8 -0.8];
        baseline_inds = round(double((opts_tactile{tact_session_i}.preStim+baseline_range)).*double(opts_tactile{tact_session_i}.fps));
        ROI_mat_dFF = zeros(size(ROI_mat));
        for trial_i = 1:size(ROI_mat, 1)
            for roi_i = 1:size(ROI_mat, 2)
                trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
%                 ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0);
                ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
            end
        end
%         ROI_mat_visual{vis_session_i} = ROI_mat_dFF;
    stimulus = 'visual_and_somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_tactile{tact_session_i}.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;

    stimulus = 'visual';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_tactile{tact_session_i}.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_tactile{tact_session_i}.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts_tactile{tact_session_i}.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    
    outcome = 'FA';
    condition5_inds = logical(strcmp(opts_tactile{tact_session_i}.outcome, outcome));
    
    outcome = 'H';
    condition6_inds = logical(strcmp(opts_tactile{tact_session_i}.outcome, outcome));
    
    
    condition1_dff = ROI_mat_dFF(condition1_inds, :, :); % vs hit
    condition2_dff = ROI_mat_dFF(condition2_inds, :, :); % v fa
    condition3_dff = ROI_mat_dFF(condition3_inds, :, :); % s hit
    condition4_dff = ROI_mat_dFF(condition4_inds, :, :); % none fa
    condition5_dff = ROI_mat_dFF(condition5_inds, :, :); % fa
    condition6_dff = ROI_mat_dFF(condition6_inds, :, :); % hit
    for roi = 1:length(region_acronyms)
        try
            AUC_vs_hit_s_hit(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition1_dff, condition3_dff);
            AUC_vs_hit_v_fa(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition1_dff, condition2_dff);
            AUC_s_hit_none_fa(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition3_dff, condition4_dff);
            AUC_vs_hit_vs_none_fa_tactile(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition1_dff, condition4_dff);
        catch
            continue
        end
    end    
    catch
        fprintf('No data for session %s\n', tactile_sessions{tact_session_i});
        continue
    end
end
%% passive
AUC_vs_vs_v = zeros(length(passive_sessions), length(region_acronyms));
AUC_vs_vs_s = zeros(length(passive_sessions), length(region_acronyms));
AUC_v_vs_none = zeros(length(passive_sessions), length(region_acronyms));
AUC_s_vs_none = zeros(length(passive_sessions), length(region_acronyms));
% load selected visual sessions and compute dFF
for tact_session_i = 1:length(passive_sessions)
    opts_tactile{tact_session_i} = load(fullfile(analysis_folder, passive_sessions{tact_session_i}, '\behaviour_imaging_synched.mat'));
    opts_tactile{tact_session_i}.N_TRIALS = length(opts_tactile{tact_session_i}.stimulus);
    opts_tactile{tact_session_i}.trials = cell(1, opts_tactile{tact_session_i}.N_TRIALS);
    opts_tactile{tact_session_i}.imgSize = [512,512];
    opts_tactile{tact_session_i} = getPreStim(opts_tactile{tact_session_i});
    opts_tactile{tact_session_i} = getStimDuration(opts_tactile{tact_session_i});
    opts_tactile{tact_session_i} = getActiveTrials(opts_tactile{tact_session_i}, 20); % window_size = 20
    opts_tactile{tact_session_i}.region_acronyms = region_acronyms;
    try
        opts_tactile{tact_session_i}.fps = double(opts_tactile{tact_session_i}.fps);
    catch
        opts_tactile{tact_session_i}.fps = double(25);
    end
    opts_tactile{tact_session_i}.stimStartFrame = round(opts_tactile{tact_session_i}.preStim*opts_tactile{tact_session_i}.fps);
    
    try
        ROI_mat = load(fullfile(analysis_folder, passive_sessions{tact_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
        baseline_range = [-1.8 -0.8];
        baseline_inds = round(double((opts_tactile{tact_session_i}.preStim+baseline_range)).*double(opts_tactile{tact_session_i}.fps));
        ROI_mat_dFF = zeros(size(ROI_mat));
        for trial_i = 1:size(ROI_mat, 1)
            for roi_i = 1:size(ROI_mat, 2)
                trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
                ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
            end
        end
%         ROI_mat_visual{vis_session_i} = ROI_mat_dFF;
    stimulus = 'visual_and_somatosensory';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    condition1_inds = stimulus_inds;

    stimulus = 'visual';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    condition2_inds = stimulus_inds;
    
    stimulus = 'somatosensory';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    condition3_inds = stimulus_inds;
    
    stimulus = 'none';
    stimulus_inds = logical(strcmp(opts_tactile{tact_session_i}.stimulus, stimulus));
    condition4_inds = stimulus_inds;
    
    
    condition1_dff = ROI_mat_dFF(condition1_inds, :, :); % vs
    condition2_dff = ROI_mat_dFF(condition2_inds, :, :); % v
    condition3_dff = ROI_mat_dFF(condition3_inds, :, :); % s
    condition4_dff = ROI_mat_dFF(condition4_inds, :, :); % none
    
    for roi = 1:length(region_acronyms)
        try
            AUC_vs_vs_v(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition1_dff, condition2_dff);
            AUC_vs_vs_s(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition1_dff, condition3_dff);
            AUC_v_vs_none(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition2_dff, condition4_dff);
            AUC_s_vs_none(tact_session_i, roi) = AUC_ROI_dFF_v2(opts_tactile{tact_session_i}, region_acronyms{roi}, condition3_dff, condition4_dff);
        catch
            continue
        end
    end    
    catch
        error('No ROI mat found!');
    end
end


%% plotting results visual
AUC_vs_hit_v_hit(AUC_vs_hit_v_hit<0.5) = nan;
AUC_vs_hit_s_fa(AUC_vs_hit_s_fa<0.5) = nan;
AUC_v_hit_none_fa(AUC_v_hit_none_fa<0.5) = nan;
AUC_vs_hit_vs_none_fa_visual(AUC_vs_hit_vs_none_fa_visual<0.5) = nan;

AUC_vs_hit_v_hit = AUC_vs_hit_v_hit(:, ROI_inds);
AUC_vs_hit_s_fa = AUC_vs_hit_s_fa(:, ROI_inds);
AUC_v_hit_none_fa = AUC_v_hit_none_fa(:, ROI_inds);
AUC_vs_hit_vs_none_fa_visual = AUC_vs_hit_vs_none_fa_visual(:, ROI_inds);

AUC_vs_hit_s_hit(AUC_vs_hit_s_hit<0.5) = nan;
AUC_vs_hit_v_fa(AUC_vs_hit_v_fa<0.5) = nan;
AUC_s_hit_none_fa(AUC_s_hit_none_fa<0.5) = nan;
AUC_vs_hit_vs_none_fa_tactile(AUC_vs_hit_vs_none_fa_tactile<0.5) = nan;

AUC_vs_hit_s_hit = AUC_vs_hit_s_hit(:, ROI_inds);
AUC_vs_hit_v_fa = AUC_vs_hit_v_fa(:, ROI_inds);
AUC_s_hit_none_fa = AUC_s_hit_none_fa(:, ROI_inds); 
AUC_vs_hit_vs_none_fa_tactile = AUC_vs_hit_vs_none_fa_tactile(:, ROI_inds);

% AUC_vs_vs_v(AUC_vs_vs_v<0.5) = nan;
% AUC_vs_vs_s(AUC_vs_vs_s<0.5) = nan;
% AUC_v_vs_none(AUC_v_vs_none<0.5) = nan;
% AUC_s_vs_none(AUC_s_vs_none<0.5) = nan;
% 
% AUC_vs_vs_v = AUC_vs_vs_v(:, ROI_inds);
% AUC_vs_vs_s = AUC_vs_vs_s(:, ROI_inds);
% AUC_v_vs_none = AUC_v_vs_none(:, ROI_inds);
% AUC_s_vs_none = AUC_s_vs_none(:, ROI_inds);
%%
figure('Name', 'Passive context');
colors = lines(length(passive_sessions));
h = zeros(length(passive_sessions), 1);
tiledlayout(4,1,'TileSpacing', 'tight', 'Padding', 'tight');
ax1 = nexttile;
mean_resp = nanmedian(AUC_vs_vs_v);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_vs_v = AUC_vs_vs_v(:, idx);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_vs_vs_v, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(passive_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_vs_v(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_vs_v(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
legend(h, tactile_sessions, 'Location', 'Best');
title('Visual + Tactile vs Visual')

ax2 = nexttile;
h = zeros(length(passive_sessions), 1);
mean_resp = nanmedian(AUC_vs_vs_s);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_vs_s = AUC_vs_vs_s(:, idx);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
% figure('Name', 'Visual context target + distractor vs distractor')
boxplot(AUC_vs_vs_s, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(passive_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_vs_s(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_vs_s(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual + Tactile vs Tactile')

ax3 = nexttile;
mean_resp = nanmedian(AUC_v_vs_none);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_v_vs_none = AUC_v_vs_none(:, idx);
h = zeros(length(passive_sessions), 1);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
% figure('Name', 'Visual context target + distractor vs distractor')
boxplot(AUC_v_vs_none, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(passive_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_v_vs_none(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_v_vs_none(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual vs None')

ax4 = nexttile;
mean_resp = nanmedian(AUC_s_vs_none);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_s_vs_none = AUC_s_vs_none(:, idx);
h = zeros(length(passive_sessions), 1);
% figure('Name', 'Visual context target + distractor vs distractor')
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_s_vs_none, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(passive_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_s_vs_none(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_s_vs_none(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Tactile vs None')
linkaxes([ax1 ax2 ax3 ax4],'y')
%%
figure('Name', 'VS hit vs None FA')
colors_visual = lines(length(visual_sessions));
colors_tactile = lines(length(tactile_sessions));
h1 = zeros(length(visual_sessions), 1);
h2 = zeros(length(tactile_sessions), 1);
tiledlayout(2,1,'TileSpacing', 'tight', 'Padding', 'tight');
mean_resp = nanmedian(AUC_vs_hit_vs_none_fa_visual);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_vs_none_fa_visual = AUC_vs_hit_vs_none_fa_visual(:, idx);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_vs_hit_vs_none_fa_visual, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(tactile_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_vs_none_fa_visual(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_vs_none_fa_visual(row, col), 'o', ...
                 'MarkerEdgeColor', colors_visual(row,:), 'MarkerFaceColor', colors_visual(row, :));
        end
    end
    h1(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors_visual(row,:), 'MarkerFaceColor', colors_visual(row, :), 'MarkerSize', 8);
end
hold off
legend(h1, tactile_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs Tactile (Hit)')

%%
figure('Name', 'Tactile context');
colors = lines(length(tactile_sessions));
h = zeros(length(tactile_sessions), 1);
tiledlayout(4,1,'TileSpacing', 'tight', 'Padding', 'tight');
ax1 = nexttile;
mean_resp = nanmedian(AUC_vs_hit_s_hit);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_s_hit = AUC_vs_hit_s_hit(:, idx);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_vs_hit_s_hit, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(tactile_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_s_hit(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_s_hit(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
legend(h, tactile_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs Tactile (Hit)')

ax2 = nexttile;
h = zeros(length(tactile_sessions), 1);
mean_resp = nanmedian(AUC_vs_hit_v_fa);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_v_fa = AUC_vs_hit_v_fa(:, idx);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
% figure('Name', 'Visual context target + distractor vs distractor')
boxplot(AUC_vs_hit_v_fa, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(tactile_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_v_fa(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_v_fa(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs Visual (FA)')

ax3 = nexttile;
mean_resp = nanmedian(AUC_s_hit_none_fa);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_s_hit_none_fa = AUC_s_hit_none_fa(:, idx);
h = zeros(length(tactile_sessions), 1);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
% figure('Name', 'Visual context target + distractor vs distractor')
boxplot(AUC_s_hit_none_fa, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(tactile_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_s_hit_none_fa(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_s_hit_none_fa(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Tactile(Hit) vs None (FA)')

ax4 = nexttile;
mean_resp = nanmedian(AUC_vs_hit_vs_none_fa_tactile);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_vs_none_fa_tactile = AUC_vs_hit_vs_none_fa_tactile(:, idx);
h = zeros(length(tactile_sessions), 1);
% figure('Name', 'Visual context target + distractor vs distractor')
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_vs_hit_vs_none_fa_tactile, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(tactile_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_vs_none_fa_tactile(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_vs_none_fa_tactile(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs None (FA)')
linkaxes([ax1 ax2 ax3 ax4],'y')
%%
figure('Name', 'Visual context');
colors = lines(length(visual_sessions));
h = zeros(length(visual_sessions), 1);
tiledlayout(4,1,'TileSpacing', 'tight', 'Padding', 'tight');
ax1 = nexttile;
mean_resp = nanmedian(AUC_vs_hit_v_hit);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_v_hit = AUC_vs_hit_v_hit(:, idx);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_vs_hit_v_hit, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(visual_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_v_hit(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_v_hit(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
legend(h, visual_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs Visual (Hit)')

ax2 = nexttile;
mean_resp = nanmedian(AUC_vs_hit_s_fa);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_s_fa = AUC_vs_hit_s_fa(:, idx);
h = zeros(length(visual_sessions), 1);
% figure('Name', 'Visual context target + distractor vs distractor')
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_vs_hit_s_fa, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(visual_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_s_fa(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_s_fa(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs Tactile (FA)')

ax3 = nexttile;
mean_resp = nanmedian(AUC_v_hit_none_fa);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_v_hit_none_fa = AUC_v_hit_none_fa(:, idx);
h = zeros(length(visual_sessions), 1);
% figure('Name', 'Visual context target + distractor vs distractor')
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
boxplot(AUC_v_hit_none_fa, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(visual_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_v_hit_none_fa(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_v_hit_none_fa(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual(Hit) vs None (FA)')

ax4 = nexttile;
mean_resp = nanmedian(AUC_vs_hit_vs_none_fa_visual);
[mean_sorted, idx] = sort(mean_resp, 'descend');
AUC_vs_hit_vs_none_fa_visual = AUC_vs_hit_vs_none_fa_visual(:, idx);
h = zeros(length(visual_sessions), 1);
x_label = region_acronyms(ROI_inds);
x_label = x_label(idx);
% figure('Name', 'Visual context target + distractor vs distractor')
boxplot(AUC_vs_hit_vs_none_fa_visual, 'PlotStyle', 'traditional', 'Labels', x_label)
hold on
for row = 1:length(visual_sessions)
    for col = 1:length(region_acronyms(ROI_inds))
        % Check if the data point is NaN
        if ~isnan(AUC_vs_hit_vs_none_fa_visual(row, col))
            % Plot the non-NaN data point for this session
            plot(col, AUC_vs_hit_vs_none_fa_visual(row, col), 'o', ...
                 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :));
        end
    end
    h(row) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(row,:), 'MarkerFaceColor', colors(row, :), 'MarkerSize', 8);
end
hold off
% legend(h, visual_sessions, 'Location', 'Best');
title('Visual + Tactile (Hit) vs None (FA)')
linkaxes([ax1 ax2 ax3 ax4],'y')


