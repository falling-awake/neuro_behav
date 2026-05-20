cluster = false;
addpath(genpath(pwd));
if cluster
    grand_location = '/mnt/boninlab/boninlabwip2024/data';
    raw_data = '1photon/raw';
    analysis_data = 'analysis';
else
    grand_location = 'E:\data';
    raw_data = '1photon\raw';
    analysis_data = 'analysis';
end
if cluster
    sessions = {'231219_MG024_smooth_monocular__no_cam_MG/run00_125733_06_allStim_visual_smooth_monocular', '240111_MG024__no_cam_MG/run00_164129_06_allStim_visual_smooth_monocular', ...
        '240112_MG024__no_cam_MG/run00_085228_06_allStim_visual_smooth_monocular', '240220_MG025_rewardVisual__no_cam_MG/run00_155717_06_allStim_visual_smooth_monocular', ...
        '240222_MG025_rewardVisual__no_cam_MG/run00_091515_06_allStim_visual_smooth_monocular', '231220_MG022_smooth_monocular_tactileCR__no_cam_MG/run00_165737_07_reward_tactile_smooth_monocular_learnCR', ...
        '240111_MG022_tactile__no_cam_MG/run00_123838_07_reward_tactile_smooth_monocular'};
else
    % run next
    % sessions = {'240415_MG026_passive_monocular__no_cam_MG\run00_142427_00_allStim_passive_monocular'};

    % sessions =
    % {'240125_MG024_tactile__no_cam_MG\run00_111535_07_reward_tactile_smooth_monocular',
    % '240129_MG024_tactile__no_cam_MG\run00_102802_07_reward_tactile_smooth_monocular'};

    % to do:
    % '240124_MG024_tactile__no_cam_MG\run00_092818_07_reward_tactile_smooth_monocular' '240112_MG025_passive_monocular__no_cam_MG\run00_132713_00_allStim_passive_monocular',
    sessions = {'240325_MG025_rewardTactile__no_cam_MG\run00_154517_07_reward_tactile_smooth_monocular', '231102_MG024_2x_Passive__no_cam_MG\run00_174715_00_allStim_passive'};

%       sessions = {'231102_MG022_2x_Passive__no_cam_MG\run00_150714_00_allStim_passive'};
%       sessions = {'231211_MG022_smooth_monocular__no_cam_MG\run00_143348_06_allStim_visual_smooth_monocular'};
%      sessions = {'240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular', '240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular'};
% 
% 
% '240117_MG022_tactile__no_cam_MG\run00_134034_07_reward_tactile_smooth_monocular', ...
%     '240123_MG024_tactile__no_cam_MG\run00_134138_07_reward_tactile_smooth_monocular', '240124_MG024_tactile__no_cam_MG\run00_092818_07_reward_tactile_smooth_monocular', ...
%     '240125_MG024_tactile__no_cam_MG\run00_111535_07_reward_tactile_smooth_monocular', '240129_MG024_tactile__no_cam_MG\run00_102802_07_reward_tactile_smooth_monocular'};
% 

%       sessions = {'231213_MG022_smooth_monocular__no_cam_MG\run00_110201_06_allStim_visual_smooth_monocular'};
%     sessions = {'240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular', '240228_MG025_rewardVisual__no_cam_MG\run00_125441_06_allStim_visual_smooth_monocular', ...
%     '240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular', '240117_MG022_tactile__no_cam_MG\run00_134034_07_reward_tactile_smooth_monocular', ...
%     '240123_MG024_tactile__no_cam_MG\run00_134138_07_reward_tactile_smooth_monocular', '240124_MG024_tactile__no_cam_MG\run00_092818_07_reward_tactile_smooth_monocular', ...
%     '240125_MG024_tactile__no_cam_MG\run00_111535_07_reward_tactile_smooth_monocular', '240129_MG024_tactile__no_cam_MG\run00_102802_07_reward_tactile_smooth_monocular'};


%      sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG\run00_165737_07_reward_tactile_smooth_monocular_learnCR', ...
%     '240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular', '240228_MG025_rewardVisual__no_cam_MG\run00_125441_06_allStim_visual_smooth_monocular', ...
%     '240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular', '240117_MG022_tactile__no_cam_MG\run00_134034_07_reward_tactile_smooth_monocular', ...
%     '240123_MG024_tactile__no_cam_MG\run00_134138_07_reward_tactile_smooth_monocular', '240124_MG024_tactile__no_cam_MG\run00_092818_07_reward_tactile_smooth_monocular', ...
%     '240125_MG024_tactile__no_cam_MG\run00_111535_07_reward_tactile_smooth_monocular', '240129_MG024_tactile__no_cam_MG\run00_102802_07_reward_tactile_smooth_monocular'};

%     sessions = {'231219_MG024_smooth_monocular__no_cam_MG\run00_125733_06_allStim_visual_smooth_monocular', '240111_MG024__no_cam_MG\run00_164129_06_allStim_visual_smooth_monocular', ...
%     '240112_MG024__no_cam_MG\run00_085228_06_allStim_visual_smooth_monocular', '240220_MG025_rewardVisual__no_cam_MG\run00_155717_06_allStim_visual_smooth_monocular', ...
%     '240222_MG025_rewardVisual__no_cam_MG\run00_091515_06_allStim_visual_smooth_monocular', '231220_MG022_smooth_monocular_tactileCR__no_cam_MG\run00_165737_07_reward_tactile_smooth_monocular_learnCR', ...
%     '240111_MG022_tactile__no_cam_MG\run00_123838_07_reward_tactile_smooth_monocular'};
end

for i = 1:length(sessions)
    if cluster
        tmp = split(sessions{i}, '/');
    else
        tmp = split(sessions{i}, '\');
    end
    data_exists = isfolder(fullfile(grand_location, raw_data, sessions{i}));
    analysis_exists = isfolder(fullfile(grand_location, analysis_data, tmp{1}));
    fprintf('Data folder %s exists %s \n', fullfile(grand_location, raw_data, sessions{i}), string(data_exists));
    fprintf('Analysis folder %s exists %s \n', fullfile(grand_location, analysis_data, tmp{1}), string(analysis_exists));
    fprintf('Masks.mat exists %s \n', string(isfile(fullfile(grand_location, analysis_data, tmp{1}, 'masks.mat'))));
    fprintf('registered_map_bothHS.mat exists %s \n', string(isfile(fullfile(grand_location, analysis_data, tmp{1}, 'registered_map_bothHS.mat'))));
    if (data_exists&&analysis_exists)
        fprintf('Starting to process data');
        session_dir = fullfile(grand_location, raw_data, sessions{i});
        analysis_folder = fullfile(grand_location, analysis_data);
        session_name = tmp{1};
        runAnalysis(session_dir, analysis_folder, session_name); % self-explanatory, he-he (just joking, function of memory map demo script)
    end
end