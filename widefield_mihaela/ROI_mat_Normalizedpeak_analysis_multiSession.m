visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231213_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG'};
passive_sessions = {'231102_MG022_2x_Passive__no_cam_MG', '231102_MG024_2x_Passive__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240201_MG024_tactile__no_cam_MG', 'registered_map.mat')).region_acronyms;
% ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp', 'RSPv', 'RSPd'};
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'RSPv', 'RSPd'};
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), region_acronyms, 'UniformOutput', true));
%%

% load selected visual sessions and compute dFF
condition_mean_visual = zeros(length(visual_sessions), length(ROI_inds));
condition_sem_visual = zeros(length(visual_sessions), length(ROI_inds));

condition4_mean = zeros(length(visual_sessions), length(ROI_inds));
condition4_sem = zeros(length(visual_sessions), length(ROI_inds));
for vis_session_i = 1:length(visual_sessions)
    opts = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    try
        ROI_mat = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
        baseline_range = [-1.8 -0.8];
        baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
        ROI_mat_dFF = zeros(size(ROI_mat));
        for trial_i = 1:size(ROI_mat, 1)
            for roi_i = 1:size(ROI_mat, 2)
                trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
                ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
            end
        end
    catch
        error('ROI mat not found');
    end
    ROI_mat_dFF = ROI_mat_dFF(:, ROI_inds, :);
    stimulus = 'visual_and_somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;
    active_imaged = logical(opts.activeTrials)&logical(opts.imaged);
    condition1_inds = condition1_inds&active_imaged;
    % V+S hit sensory stimulation phase
    ROI_mat_dFF = ROI_mat_dFF(condition1_inds, :, round(opts.preStim*opts.fps:(opts.preStim*opts.fps + opts.stimDur*opts.fps)-1));
    peak_response = max(reshape(ROI_mat_dFF, sum(condition1_inds), []), [], [1 2]);
    ROI_mat_normalized = zeros(size(ROI_mat_dFF));
    for trial_i = 1:sum(condition1_inds)
        for roi_i = 1:length(ROI_inds)
            ROI_mat_normalized(trial_i, roi_i, :) = squeeze(ROI_mat_dFF(trial_i, roi_i, :))./peak_response;
        end
    end
    
    for roi_i = 1:length(ROI_inds)
        max_vec = zeros(1, sum(condition1_inds));
        sem_vec = zeros(1, sum(condition1_inds));
        for trial_i = 1:sum(condition1_inds)
            max_vec(trial_i) = max(squeeze(ROI_mat_normalized(trial_i, roi_i, :)));
        end
        condition_mean_visual(vis_session_i, roi_i) = mean(max_vec);
        condition_sem_visual(vis_session_i, roi_i) = std(max_vec)/sqrt(length(max_vec));
    end
    
end
%%
condition_mean_tactile = zeros(length(tactile_sessions), length(ROI_inds));
condition_sem_tactile = zeros(length(tactile_sessions), length(ROI_inds));

for tact_session_i = 1:length(tactile_sessions)
    opts = load(fullfile(analysis_folder, tactile_sessions{tact_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    
    if strcmp(tactile_sessions{tact_session_i}, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
        opts = cutSession(opts, 450);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240124_MG024_tactile__no_cam_MG')
        opts = cutSession(opts, 300);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240125_MG024_tactile__no_cam_MG')
        opts = cutSession(opts, 350);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240126_MG024_tactile__no_cam_MG')
        opts = cutSession(opts, 300);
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
        baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
        ROI_mat_dFF = zeros(size(ROI_mat));
        for trial_i = 1:size(ROI_mat, 1)
            for roi_i = 1:size(ROI_mat, 2)
                trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
                ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
            end
        end
    catch
        error('ROI mat not found');
    end
    
    ROI_mat_dFF = ROI_mat_dFF(:, ROI_inds, :);
    stimulus = 'visual_and_somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;
    active_imaged = logical(opts.activeTrials)&logical(opts.imaged);
    condition1_inds = condition1_inds&active_imaged;
    % V+S hit sensory stimulation phase
    ROI_mat_dFF = ROI_mat_dFF(condition1_inds, :, round(opts.preStim*opts.fps:(opts.preStim*opts.fps + opts.stimDur*opts.fps)-1));
    peak_response = max(reshape(ROI_mat_dFF, sum(condition1_inds), []), [], [1 2]);
    ROI_mat_normalized = zeros(size(ROI_mat_dFF));
    for trial_i = 1:sum(condition1_inds)
        for roi_i = 1:length(ROI_inds)
            ROI_mat_normalized(trial_i, roi_i, :) = squeeze(ROI_mat_dFF(trial_i, roi_i, :))./peak_response;
        end
    end
    
    for roi_i = 1:length(ROI_inds)
        max_vec = zeros(1, sum(condition1_inds));
        sem_vec = zeros(1, sum(condition1_inds));
        for trial_i = 1:sum(condition1_inds)
            max_vec(trial_i) = max(squeeze(ROI_mat_normalized(trial_i, roi_i, :)));
        end
        condition_mean_tactile(tact_session_i, roi_i) = mean(max_vec);
        condition_sem_tactile(tact_session_i, roi_i) = std(max_vec)/sqrt(length(max_vec));
    end
end
%%
condition_mean_passive = zeros(length(passive_sessions), length(ROI_inds));
condition_sem_passive = zeros(length(passive_sessions), length(ROI_inds));
for pass_session_i = 1:length(passive_sessions)
    opts = load(fullfile(analysis_folder, passive_sessions{pass_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    
   
    try
        ROI_mat = load(fullfile(analysis_folder, passive_sessions{pass_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
        baseline_range = [-1.8 -0.8];
        baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
        ROI_mat_dFF = zeros(size(ROI_mat));
        for trial_i = 1:size(ROI_mat, 1)
            for roi_i = 1:size(ROI_mat, 2)
                trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
                f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
                ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
            end
        end
    catch
        error('ROI mat not found');
    end
    
    ROI_mat_dFF = ROI_mat_dFF(:, ROI_inds, :);
    stimulus = 'visual_and_somatosensory';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    active_imaged = logical(opts.activeTrials)&logical(opts.imaged);
    condition1_inds = stimulus_inds&active_imaged;
    % V+S hit sensory stimulation phase
    ROI_mat_dFF = ROI_mat_dFF(condition1_inds, :, round(opts.preStim*opts.fps:(opts.preStim*opts.fps + opts.stimDur*opts.fps)-1));
    peak_response = max(reshape(ROI_mat_dFF, sum(condition1_inds), []), [], [1 2]);
    ROI_mat_normalized = zeros(size(ROI_mat_dFF));
    for trial_i = 1:sum(condition1_inds)
        for roi_i = 1:length(ROI_inds)
            ROI_mat_normalized(trial_i, roi_i, :) = squeeze(ROI_mat_dFF(trial_i, roi_i, :))./peak_response;
        end
    end
    
    for roi_i = 1:length(ROI_inds)
        max_vec = zeros(1, sum(condition1_inds));
        sem_vec = zeros(1, sum(condition1_inds));
        for trial_i = 1:sum(condition1_inds)
            max_vec(trial_i) = max(squeeze(ROI_mat_normalized(trial_i, roi_i, :)));
        end
        condition_mean_passive(pass_session_i, roi_i) = mean(max_vec);
        condition_sem_passive(pass_session_i, roi_i) = std(max_vec)/sqrt(length(max_vec));
    end
end
%%
figure('Name', 'Normalized peak responses');
ax1 = subplot(1,3,1);
colors = lines(length(passive_sessions));
h = zeros(length(passive_sessions), 1);
mean_resp = mean(condition_mean_passive);
[mean_sorted, idx] = sort(mean_resp, 'descend');
condition_mean_passive = condition_mean_passive(:, idx);
for pass_session_i = 1:length(passive_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition_mean_passive(pass_session_i, roi), 'o', 'MarkerEdgeColor', colors(pass_session_i, :), 'MarkerFaceColor', colors(pass_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition_mean_passive(pass_session_i, roi), condition_sem_passive(pass_session_i, roi), 'Color', colors(pass_session_i, :), 'LineWidth', 2);
    end
    h(pass_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(pass_session_i,:), 'MarkerFaceColor', colors(pass_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, passive_sessions, 'Location', 'best', 'FontSize', 12);
ylabel('Normalized peak responses')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ax1.XAxis.FontSize = 14;
ax1.YAxis.FontSize = 14;
pbaspect([1 1 1])
title('Visual + Tactile, Passive Context', 'FontSize', 16);

ax2 = subplot(1, 3, 2);
colors = lines(length(visual_sessions));
h = zeros(length(visual_sessions), 1);
mean_resp = mean(condition_mean_visual);
[mean_sorted, idx] = sort(mean_resp, 'descend');
condition_mean_visual = condition_mean_visual(:, idx);
for vis_session_i = 1:length(visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition_mean_visual(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition_mean_visual(vis_session_i, roi), condition_sem_visual(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
    h(vis_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(vis_session_i,:), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, visual_sessions, 'Location', 'best', 'FontSize', 12);
ylabel('Normalized peak responses')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ax2.XAxis.FontSize = 14;
ax2.YAxis.FontSize = 14;
pbaspect([1 1 1])
title('Visual + Tactile Hit, Visual Context', 'FontSize', 16)


ax3 = subplot(1,3,3);
colors = lines(length(tactile_sessions));
h = zeros(length(tactile_sessions), 1);
mean_resp = mean(condition_mean_tactile);
[mean_sorted, idx] = sort(mean_resp, 'descend');
condition_mean_tactile = condition_mean_tactile(:, idx);
for tact_session_i = 1:length(tactile_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition_mean_tactile(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition_mean_tactile(tact_session_i, roi), condition_sem_tactile(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
    h(tact_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(tact_session_i,:), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, tactile_sessions, 'Location', 'bestoutside', 'FontSize', 12);
% ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ax3.XAxis.FontSize = 14;
ax3.YAxis.FontSize = 14;
pbaspect([1 1 1])
title('Visual + Tactile Hit, Tactile Context', 'FontSize', 16)
%%

