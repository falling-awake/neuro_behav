visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', ...
    '231213_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', ...
    '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG', ...
    '240220_MG025_rewardVisual__no_cam_MG', '240222_MG025_rewardVisual__no_cam_MG'}; % run for 240228
% visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG', '240220_MG025_rewardVisual__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', ...
    '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG', ...
    '240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', ...
    '240201_MG024_tactile__no_cam_MG', '240321_MG025_rewardTactile__no_cam_MG', ...
    '240322_MG025_rewardTactile__no_cam_MG', '240325_MG025_rewardTactile__no_cam_MG', ...
    '240326_MG025_rewardTactile__no_cam_MG'};
%tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG'};
passive_sessions = {'231102_MG022_2x_Passive__no_cam_MG', '231102_MG024_2x_Passive__no_cam_MG', '240415_MG026_passive_monocular__no_cam_MG', '240415_MP003_passive_monocular__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240201_MG024_tactile__no_cam_MG', 'registered_map.mat')).region_acronyms;
n_regions = length(region_acronyms); % all
n_permutations = 1000;

% AUC_ROI_permuted: sessions X n_permutations X n_conditions X n_regions
% conditions: Visual + Tactile vs Tactile; Visual + Tactile vs Visual;
% Visual + Tactile vs None; Tactile vs None; Visual vs None
%%
% both contexts: runs in about 20-25 min
analysis_folder = 'E:\data\analysis';
tic
[AUC_ROI_permuted_tactile, AUC_ROI_tactile] = runPermutation(analysis_folder, tactile_sessions, n_permutations, n_regions);
[AUC_ROI_permuted_visual, AUC_ROI_visual] = runPermutation(analysis_folder, visual_sessions, n_permutations, n_regions);
%%
[AUC_ROI_permuted_passive, AUC_ROI_passive] = runPermutation(analysis_folder, passive_sessions, n_permutations, n_regions);
%%
toc
% most basic p-value calculation
p_values_visual = zeros(length(visual_sessions), 5,n_regions);
p_values_tactile = zeros(length(tactile_sessions), 5, n_regions);
p_values_passive = zeros(length(passive_sessions), 5, n_regions);
z_visual = zeros(length(visual_sessions), 5,n_regions);
z_tactile = zeros(length(tactile_sessions), 5,n_regions);
z_passive = zeros(length(passive_sessions), 5, n_regions);

for session_i = 1:length(passive_sessions)
    for condition_i = 1:5
        for roi_i = 1:n_regions
            permutation_auc = squeeze(AUC_ROI_permuted_passive(session_i, :, condition_i, roi_i));
            observed_auc = AUC_ROI_passive(session_i, condition_i, roi_i);
            p_values_passive(session_i, condition_i, roi_i) = (sum(abs(permutation_auc - mean(permutation_auc)) >= abs(observed_auc - mean(permutation_auc))) + 1) / (n_permutations + 1);
            z_passive(session_i, condition_i, roi_i) = (observed_auc - mean(permutation_auc))./std(permutation_auc);
        end
    end    
end

for session_i = 1:length(visual_sessions)
    for condition_i = 1:5
        for roi_i = 1:n_regions
            permutation_auc = squeeze(AUC_ROI_permuted_visual(session_i, :, condition_i, roi_i));
            observed_auc = AUC_ROI_visual(session_i, condition_i, roi_i);
            p_values_visual(session_i, condition_i, roi_i) = (sum(abs(permutation_auc - mean(permutation_auc)) >= abs(observed_auc - mean(permutation_auc))) + 1) / (n_permutations + 1);
            z_visual(session_i, condition_i, roi_i) = (observed_auc - mean(permutation_auc))./std(permutation_auc);
        end
    end    
end

for session_i = 1:length(tactile_sessions)
    for condition_i = 1:5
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
adjusted_p_passive = zeros(size(p_values_passive));

for session_i = 1:length(passive_sessions)
    p_val_session = reshape(squeeze(p_values_passive(session_i, :, :)), 1, []);
    ranks_session = tiedrank(p_val_session);
    adjustment = p_val_session*length(p_val_session)./ranks_session;
    adjusted_p_passive(session_i, :, :) = reshape(arrayfun(@(i) min(1, min(adjustment(ranks_session >= ranks_session(i)))), 1:length(p_val_session)), [n_conditions, n_regions]);
end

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
conditions = {'vistact_vs_tact', 'vistact_vs_vis', 'vistact_vs_none', 'vis_vs_none', 'tact_vs_none'}';
% mouse_id_visual = {'MG022', 'MG022', 'MG022', 'MG024', 'MG024', 'MG024'};
mouse_id_visual = {'MG022', 'MG022', 'MG022', 'MG024', 'MG024', 'MG024', 'MG025', 'MG025'};
mouse_id_tactile = {'MG022', 'MG022', 'MG022', 'MG024', 'MG024', 'MG024', 'MG024', ...
    'MG024', 'MG024', 'MG025', 'MG025', 'MG025', 'MG025'};
mouse_id_passive = {'MG022', 'MG024', 'MG026', 'MP003'};

AUC_pas = AUC_ROI_passive(:);
p_pas = adjusted_p_passive(:);
z_pas = z_passive(:);
ROIs_pas = cell(size(AUC_ROI_passive));
mice_pas = cell(size(AUC_ROI_passive));
conditions_pas = cell(size(AUC_ROI_passive));
for col_i = 1:size(AUC_ROI_passive, 1)
    ROIs_pas(col_i, :,:) = repmat(region_acronyms, 5,1);
    conditions_pas(col_i, :,:) = repmat(conditions, 1, length(region_acronyms));
end
for i = 1:size(AUC_ROI_passive, 2)
    mice_pas(:,i,:) = repmat(mouse_id_passive', [1, length(region_acronyms)]);
end
ROIs_pas = categorical(ROIs_pas(:));
conditions_pas = categorical(conditions_pas(:));
mice_pas = categorical(mice_pas(:));
context_pas = categorical(repmat({'passive'}, length(ROIs_pas), 1));
AUC_passive = table(AUC_pas, p_pas, z_pas, conditions_pas, context_pas, ROIs_pas, mice_pas, 'VariableNames', {'AUC' 'p_value' 'z_score' 'Condition' 'Context' 'ROI' 'Mouse_ID'});

AUC_vis = AUC_ROI_visual(:);
p_vis = adjusted_p_visual(:);
z_vis = z_visual(:);
ROIs_vis = cell(size(AUC_ROI_visual));
mice_vis = cell(size(AUC_ROI_visual));
conditions_vis = cell(size(AUC_ROI_visual));
for col_i = 1:size(AUC_ROI_visual, 1)
    ROIs_vis(col_i, :,:) = repmat(region_acronyms, 5,1);
    conditions_vis(col_i, :,:) = repmat(conditions, 1, length(region_acronyms));
end
for i = 1:size(AUC_ROI_visual, 2)
    mice_vis(:,i,:) = repmat(mouse_id_visual', [1, length(region_acronyms)]);
end
ROIs_vis = categorical(ROIs_vis(:));
conditions_vis = categorical(conditions_vis(:));
mice_vis = categorical(mice_vis(:));
context_vis = categorical(repmat({'attend_visual'}, length(ROIs_vis), 1));
AUC_visual = table(AUC_vis, p_vis, z_vis, conditions_vis, context_vis, ROIs_vis, mice_vis, 'VariableNames', {'AUC' 'p_value' 'z_score' 'Condition' 'Context' 'ROI' 'Mouse_ID'});

AUC_tact = AUC_ROI_tactile(:);
p_tact = adjusted_p_tactile(:);
z_tact = z_tactile(:);
ROIs_tact = cell(size(AUC_ROI_tactile));
mice_tact = cell(size(AUC_ROI_tactile));
conditions_tact = cell(size(AUC_ROI_tactile));
for col_i = 1:size(AUC_ROI_tactile, 1)
    ROIs_tact(col_i, :,:) = repmat(region_acronyms, 5,1);
    conditions_tact(col_i, :,:) = repmat(conditions, 1, length(region_acronyms));
end
for i = 1:size(AUC_ROI_tactile, 2)
    mice_tact(:,i,:) = repmat(mouse_id_tactile', [1, length(region_acronyms)]);
end
ROIs_tact = categorical(ROIs_tact(:));
conditions_tact = categorical(conditions_tact(:));
mice_tact = categorical(mice_tact(:));
context_tact = categorical(repmat({'attend_tactile'}, length(ROIs_tact), 1));
AUC_tactile = table(AUC_tact, p_tact,z_tact, conditions_tact, context_tact, ROIs_tact, mice_tact, 'VariableNames', {'AUC' 'p_value' 'z_score' 'Condition' 'Context' 'ROI' 'Mouse_ID'});

AUC_data = [AUC_passive; AUC_visual; AUC_tactile];
%% additional stats (std/sem)
std_passive = zeros(size(AUC_ROI_permuted_passive, 1), size(AUC_ROI_permuted_passive, 3), size(AUC_ROI_permuted_passive, 4));
sem_passive = zeros(size(AUC_ROI_permuted_passive, 1), size(AUC_ROI_permuted_passive, 3), size(AUC_ROI_permuted_passive, 4));
std_visual = zeros(size(AUC_ROI_permuted_visual, 1), size(AUC_ROI_permuted_visual, 3), size(AUC_ROI_permuted_visual, 4));
sem_visual = zeros(size(AUC_ROI_permuted_visual, 1), size(AUC_ROI_permuted_visual, 3), size(AUC_ROI_permuted_visual, 4));

for session_i = 1:size(AUC_ROI_permuted_passive, 1)
    for auc_i = 1:size(AUC_ROI_permuted_passive, 3)
        for roi_i = 1:size(AUC_ROI_permuted_passive, 4)
            distribution = squeeze(AUC_ROI_permuted_passive(session_i, :, auc_i, roi_i));
            std_passive(session_i, auc_i, roi_i) = std(distribution);
            sem_passive(session_i, auc_i, roi_i) = std(distribution)/sqrt(length(distribution));
        end
    end
end


for session_i = 1:size(AUC_ROI_permuted_visual, 1)
    for auc_i = 1:size(AUC_ROI_permuted_visual, 3)
        for roi_i = 1:size(AUC_ROI_permuted_visual, 4)
            distribution = squeeze(AUC_ROI_permuted_visual(session_i, :, auc_i, roi_i));
            std_visual(session_i, auc_i, roi_i) = std(distribution);
            sem_visual(session_i, auc_i, roi_i) = std(distribution)/sqrt(length(distribution));
        end
    end
end

std_tactile = zeros(size(AUC_ROI_permuted_tactile, 1), size(AUC_ROI_permuted_tactile, 3), size(AUC_ROI_permuted_tactile, 4));
sem_tactile = zeros(size(AUC_ROI_permuted_tactile, 1), size(AUC_ROI_permuted_tactile, 3), size(AUC_ROI_permuted_tactile, 4));
for session_i = 1:size(AUC_ROI_permuted_tactile, 1)
    for auc_i = 1:size(AUC_ROI_permuted_tactile, 3)
        for roi_i = 1:size(AUC_ROI_permuted_tactile, 4)
            distribution = squeeze(AUC_ROI_permuted_tactile(session_i, :, auc_i, roi_i));
            std_tactile(session_i, auc_i, roi_i) = std(distribution);
            sem_tactile(session_i, auc_i, roi_i) = std(distribution)/sqrt(length(distribution));
        end
    end
end

std_sem_table = table([std_passive(:); std_visual(:); std_tactile(:)], [sem_passive(:); sem_visual(:); sem_tactile(:)], 'VariableNames', {'std_AUC', 'sem_AUC'});
AUC_data = [AUC_data std_sem_table];
%% load pre-saved data
analysis_folder = 'E:\data\analysis';
AUC_data_struct = load(fullfile(analysis_folder, 'AUC_data_MG_experts.mat'));
AUC_ROI_permuted_tactile = AUC_data_struct.AUC_ROI_permuted_tactile;
AUC_ROI_permuted_visual = AUC_data_struct.AUC_ROI_permuted_visual;
AUC_ROI_permuted_passive = AUC_data_struct.AUC_ROI_permuted_passive;
AUC_data = AUC_data_struct.AUC_data;
region_acronyms = AUC_data_struct.region_acronyms;



%% manual definition of sky color map (gradients of blue)
map =[0.2298057	0.298717966	0.753683153
0.234299935	0.305559204	0.759874796
0.238810063	0.312388385	0.766005866
0.243336663	0.319205292	0.772075394
0.247880265	0.326009656	0.778082421
0.25244136	0.332801165	0.784026001
0.257020396	0.339579464	0.789905199
0.261617779	0.346344164	0.79571909
0.26623388	0.353094838	0.801466763
0.270869029	0.359831032	0.807147315
0.275523523	0.36655226	0.812759858
0.28019762	0.373258014	0.818303516
0.284891546	0.379947761	0.823777422
0.289605495	0.386620945	0.829180725
0.294339624	0.393276993	0.834512584
0.299094064	0.399915313	0.839772171
0.30386891	0.406535296	0.84495867
0.308664231	0.413136319	0.850071279
0.313480065	0.419717745	0.855109207
0.318316422	0.426278924	0.860071679
0.323173283	0.432819194	0.864957929
0.328050603	0.439337884	0.869767207
0.332948312	0.445834313	0.874498775
0.337866311	0.45230779	0.87915191
0.342804478	0.458757618	0.883725899
0.347762667	0.465183092	0.888220047
0.352740705	0.471583499	0.892633669
0.357738399	0.477958123	0.896966095
0.362755532	0.484306241	0.90121667
0.367791863	0.490627125	0.905384751
0.372847134	0.496920043	0.909469711
0.37792106	0.503184261	0.913470934
0.38301334	0.50941904	0.917387822
0.38812365	0.515623638	0.921219788
0.39325165	0.521797312	0.924966262
0.398396976	0.527939316	0.928626686
0.40355925	0.534048902	0.932200518
0.408738074	0.540125323	0.93568723
0.413933033	0.546167829	0.939086309
0.419143694	0.552175668	0.942397257
0.424369608	0.558148092	0.945619588
0.429610311	0.564084349	0.948752835
0.434865321	0.56998369	0.951796543
0.440134144	0.575845364	0.954750272
0.445416268	0.581668623	0.957613599
0.450711169	0.587452719	0.960386113
0.456018308	0.593196905	0.96306742
0.461337134	0.598900436	0.96565714
0.46666708	0.604562568	0.968154911
0.472007569	0.61018256	0.970560381
0.477358011	0.615759672	0.972873218
0.482717804	0.621293167	0.975093102
0.488086336	0.626782311	0.97721973
0.493462982	0.632226371	0.979252813
0.498847107	0.637624618	0.981192078
0.504238066	0.642976326	0.983037268
0.509635204	0.648280772	0.98478814
0.515037856	0.653537236	0.986444467
0.520445349	0.658745003	0.988006036
0.525857	0.66390336	0.989472652
0.531272118	0.669011598	0.990844132
0.536690004	0.674069012	0.99212031
0.542109949	0.679074903	0.993301037
0.54753124	0.684028574	0.994386177
0.552953156	0.688929332	0.995375608
0.558374965	0.693776492	0.996269227
0.563795935	0.698569369	0.997066945
0.569215322	0.703307287	0.997768685
0.574632379	0.707989572	0.99837439
0.580046354	0.712615557	0.998884016
0.585456486	0.717184578	0.999297533
0.590862011	0.721695979	0.999614929
0.596262162	0.726149107	0.999836203
0.601656165	0.730543315	0.999961374
0.607043242	0.734877964	0.999990472
0.61242261	0.739152418	0.999923544
0.617793485	0.743366047	0.999760652
0.623155076	0.747518228	0.999501871
0.628506592	0.751608345	0.999147293
0.633847237	0.755635786	0.998697024
0.639176211	0.759599947	0.998151185
0.644492714	0.763500228	0.99750991
0.649795942	0.767336039	0.996773351
0.655085089	0.771106793	0.995941671
0.660359348	0.774811913	0.995015049
0.665617908	0.778450826	0.993993679
0.670859959	0.782022968	0.992877768
0.676084688	0.78552778	0.991667539
0.681291281	0.788964712	0.990363227
0.686478925	0.792333219	0.988965083
0.691646803	0.795632765	0.987473371
0.696794099	0.798862821	0.985888369
0.701919999	0.802022864	0.984210369
0.707023684	0.805112381	0.982439677
0.712104339	0.808130864	0.980576612
0.717161148	0.811077814	0.978621507
0.722193294	0.813952739	0.976574709
0.727199962	0.816755156	0.974436577
0.732180337	0.81948459	0.972207484
0.737133606	0.82214057	0.969887816
0.742058956	0.824722639	0.967477972
0.746955574	0.827230344	0.964978364
0.751822652	0.829663241	0.962389418
0.756659379	0.832020895	0.959711569
0.761464949	0.834302879	0.956945269
0.766238556	0.836508774	0.95409098
0.770979397	0.838638169	0.951149176
0.775686671	0.840690662	0.948120345
0.780359577	0.842665861	0.945004985
0.78499732	0.84456338	0.941803607
0.789599105	0.846382843	0.938516733
0.79416414	0.848123884	0.935144898
0.798691636	0.849786142	0.931688648
0.803180808	0.85136927	0.928148539
0.807630872	0.852872925	0.92452514
0.812041048	0.854296776	0.92081903
0.81641056	0.855640499	0.917030798
0.820738635	0.856903782	0.913161047
0.825024503	0.85808632	0.909210387
0.829267397	0.859187816	0.90517944
0.833466556	0.860207984	0.901068838
0.837621221	0.861146547	0.896879224
0.841730637	0.862003236	0.892611249
0.845794055	0.862777795	0.888265576
0.849810727	0.863469972	0.883842876
0.853779913	0.864079527	0.87934383
0.857700874	0.864606232	0.874769128
0.861572878	0.865049863	0.870119469
0.865395197	0.86541021	0.865395561
0.86977749	0.863633958	0.859948576
0.874064226	0.861776352	0.854466231
0.878255583	0.859837644	0.848949435
0.882351728	0.857818097	0.843399101
0.886352818	0.85571798	0.837816138
0.890259	0.853537573	0.832201453
0.89407041	0.851277164	0.826555954
0.897787179	0.848937047	0.820880546
0.901409427	0.846517528	0.815176131
0.904937269	0.844018919	0.809443611
0.908370816	0.841441541	0.803683885
0.911710171	0.838785722	0.79789785
0.914955433	0.836051799	0.792086401
0.918106696	0.833240115	0.786250429
0.921164054	0.830351023	0.780390824
0.924127593	0.827384882	0.774508472
0.926997401	0.824342058	0.768604257
0.929773562	0.821222926	0.76267906
0.932456159	0.818027865	0.756733758
0.935045272	0.814757264	0.750769226
0.937540984	0.811411517	0.744786333
0.939943375	0.807991025	0.738785947
0.942252526	0.804496196	0.732768931
0.944468518	0.800927443	0.726736146
0.946591434	0.797285187	0.720688446
0.948621357	0.793569853	0.714626683
0.950558373	0.789781872	0.708551706
0.952402567	0.785921682	0.702464356
0.954154029	0.781989725	0.696365473
0.955812849	0.777986449	0.690255891
0.957379123	0.773912305	0.68413644
0.958852946	0.769767752	0.678007945
0.960234418	0.765553251	0.671871226
0.961523642	0.761269267	0.665727098
0.962720725	0.756916272	0.659576372
0.963825777	0.752494738	0.653419853
0.964838913	0.748005143	0.647258341
0.965760251	0.743447967	0.64109263
0.966589914	0.738823693	0.634923509
0.96732803	0.734132809	0.628751763
0.967974729	0.729375802	0.62257817
0.96853015	0.724553162	0.616403502
0.968994435	0.719665383	0.610228525
0.969367729	0.714712956	0.604054002
0.969650186	0.709696378	0.597880686
0.969841963	0.704616143	0.591709328
0.969943224	0.699472746	0.585540669
0.969954137	0.694266682	0.579375448
0.969874878	0.688998447	0.573214394
0.969705626	0.683668532	0.567058232
0.96944657	0.678277431	0.560907681
0.969097901	0.672825633	0.554763452
0.968659818	0.667313624	0.54862625
0.968132528	0.661741889	0.542496774
0.967516241	0.656110908	0.536375716
0.966811177	0.650421156	0.530263762
0.966017559	0.644673104	0.524161591
0.965135621	0.638867216	0.518069875
0.964165599	0.63300395	0.511989279
0.963107739	0.627083758	0.505920462
0.961962293	0.621107082	0.499864075
0.960729521	0.615074355	0.493820764
0.959409687	0.608986	0.487791167
0.958003065	0.602842431	0.481775914
0.956509936	0.596644046	0.475775629
0.954930586	0.590391232	0.46979093
0.95326531	0.584084361	0.463822426
0.951514411	0.57772379	0.457870719
0.949678196	0.571309856	0.451936407
0.947756983	0.564842879	0.446020077
0.945751096	0.558323158	0.440122312
0.943660866	0.551750968	0.434243684
0.941486631	0.545126562	0.428384763
0.939228739	0.538450165	0.422546107
0.936887543	0.531721972	0.41672827
0.934463404	0.524942147	0.410931798
0.931956691	0.518110821	0.40515723
0.929367782	0.511228087	0.399405096
0.92669706	0.504293997	0.393675922
0.923944917	0.49730856	0.387970225
0.921111753	0.490271735	0.382288516
0.918197974	0.483183431	0.376631297
0.915203996	0.476043498	0.370999065
0.912130241	0.468851724	0.36539231
0.908977139	0.461607831	0.359811513
0.905745128	0.454311462	0.354257151
0.902434654	0.446962183	0.348729691
0.89904617	0.439559467	0.343229596
0.895580136	0.43210269	0.33775732
0.892037022	0.424591118	0.332313313
0.888417303	0.417023898	0.326898016
0.884721464	0.409400045	0.321511863
0.880949996	0.401718425	0.316155284
0.877103399	0.393977745	0.310828702
0.873182178	0.386176527	0.305532531
0.869186849	0.378313092	0.300267182
0.865117934	0.370385535	0.295033059
0.860975962	0.362391695	0.289830559
0.85676147	0.354329127	0.284660075
0.852475004	0.346195061	0.279521991
0.848117114	0.337986361	0.27441669
0.843688361	0.329699471	0.269344545
0.839189312	0.32133036	0.264305927
0.834620542	0.312874446	0.259301199
0.829982631	0.304326513	0.254330723
0.82527617	0.295680611	0.249394851
0.820501754	0.286929926	0.244493934
0.815659988	0.278066636	0.239628318
0.810751482	0.269081721	0.234798343
0.805776855	0.259964733	0.230004348
0.800736732	0.250703507	0.225246666
0.795631745	0.24128379	0.220525627
0.790462533	0.231688768	0.215841558
0.785229744	0.221898442	0.211194782
0.779934029	0.211888813	0.20658562
0.774576051	0.201630762	0.202014392
0.769156474	0.191088518	0.197481414
0.763675975	0.180217488	0.192987001
0.758135232	0.168961101	0.188531467
0.752534934	0.157246067	0.184115123
0.746875773	0.144974956	0.179738284
0.741158452	0.132014017	0.175401259
0.735383675	0.1181719	0.171104363
0.729552157	0.103159409	0.166847907
0.723664618	0.086504694	0.162632207
0.717721782	0.067344036	0.158457578
0.711724383	0.043755173	0.154324339
0.705673158	0.01555616	0.150232812
];

%% custom color map cuz why not
map1 = brewermap(3, 'PuOr');
map2 = map1(1:3,:);

% Define the custom colormap
num_colors = 100;
map_custom = zeros(num_colors, 3);

% Define the sharp colors for high and low z-scores
% sharp_color_high = map1(end, :);
% sharp_color_low = map1(1,:); % Blue for low z-scores
sharp_color_high = [109 136 196]./256;
sharp_color_low = [242 99 34]./256;
% Define the gradient range
gradient_range = linspace(-3, 3, num_colors);

% Generate the custom colormap
for i = 1:num_colors
    if gradient_range(i) >= 2
        map_custom(i, :) = sharp_color_high;
    elseif gradient_range(i) <= -2
        map_custom(i, :) = sharp_color_low;
    else
        % Linear interpolation between colors for gradient
        t = (gradient_range(i) + 2) / 4;
        map_custom(i, :) = (1 - t) * map2(1, :) + t * map2(end, :);
    end
end


map = brewermap(7, 'PRGn');
ROIs_exclude = {'FRP', 'PL', 'VISC', 'MOB', 'ACAd', 'AUDv', 'AUDpo','AUDd', 'SSs', 'TEa', 'VISpl', 'SSp-m', 'SSp-n', 'SSp-tr', 'VISpor'};
inds_exclude = zeros(1, length(ROIs_exclude));
for i = 1:length(inds_exclude)
    inds_exclude(i) = find(strcmp(region_acronyms, ROIs_exclude{i}));
end
ROIs_inds = setxor(1:length(region_acronyms), inds_exclude);
rois_to_keep = region_acronyms(ROIs_inds);

mean_data_passive = squeeze(mean(AUC_ROI_permuted_passive, [1,2]));
mean_data_passive = mean_data_passive(:, ROIs_inds);

mean_data_visual = squeeze(mean(AUC_ROI_permuted_visual, [1,2]));
mean_data_visual = mean_data_visual(:, ROIs_inds);

mean_data_tactile = squeeze(mean(AUC_ROI_permuted_tactile, [1,2]));
mean_data_tactile = mean_data_tactile(:, ROIs_inds);
condition = 'vistact_vs_vis';
if strcmp(condition, 'vistact_vs_tact')
    condition_number = 1;
elseif strcmp(condition, 'vistact_vs_vis')
    condition_number = 2;
elseif strcmp(condition, 'vistact_vs_none')
    condition_number = 3;
elseif strcmp(condition, 'vis_vs_none')
    condition_number = 4;
elseif strcmp(condition, 'tact_vs_none')
    condition_number = 5;
end


% Filter per condition to plot 
fig = figure('Name', 'Visual+Tactile vs Visual');
fig.WindowState = 'maximized';
layout = tiledlayout(1,3);

% passive context
passive_filter = (AUC_data.Condition == condition) & (ismember(AUC_data.ROI, rois_to_keep)) & (AUC_data.Context == 'passive');
AUC_plot_pas = AUC_data(passive_filter, :);
AUC_plot_pas.ROI = categorical(AUC_plot_pas.ROI, rois_to_keep);
groupedData = varfun(@mean, AUC_plot_pas, 'InputVariables', 'AUC', 'GroupingVariables', 'ROI');
groupedData.sem_AUC = varfun(@(x) std(x)/sqrt(length(x)), AUC_plot_pas, 'InputVariables', 'AUC', 'GroupingVariables', 'ROI').Fun_AUC;
meanValues = groupedData.mean_AUC;
semValues = groupedData.sem_AUC;

ax1 = nexttile;
scatter(ax1, AUC_plot_pas.ROI, AUC_plot_pas.AUC, 50, AUC_plot_pas.z_score, 'filled', 'MarkerFaceAlpha', 0.4);
hold on
plot(ax1, unique(AUC_plot_pas.ROI), squeeze(mean_data_passive(condition_number,:)), '-k', 'LineWidth', 1)

% plot(ax1, unique(AUC_plot_pas.ROI), meanValues, '-','Color', 'k', 'DisplayName', 'Mean AUC', 'LineWidth', 2);

% Plot SEM as shaded area
% fill([1:length(unique(AUC_plot_pas.ROI)), fliplr(1:length(unique(AUC_plot_pas.ROI)))], [meanValues + semValues; flipud(meanValues - semValues)], 'k', ...
%     'FaceAlpha', 0.4, 'EdgeColor', 'none', 'DisplayName', 'SEM');

scatter(ax1, unique(AUC_plot_pas.ROI), meanValues, semValues*9000, 'MarkerFaceColor', 'k','MarkerFaceAlpha', 0.6, 'MarkerEdgeColor', 'none');
ax1.XGrid = 'on';
ax1.GridAlpha = 0.1; 
ax1.GridLineStyle = '-';

ax1.FontSize = 16;
axis square
ylabel('AUC')
title('Passive', 'FontSize', 20);
% hold on
% yline(0.5,'-','Chance', 'FontSize', 14);
colormap(flipud(map_custom))
set(gca, 'TickDir', 'out');

% Visual context
visual_filter = (AUC_data.Condition == condition) & (ismember(AUC_data.ROI, rois_to_keep)) & (AUC_data.Context == 'attend_visual');
AUC_plot_vis = AUC_data(visual_filter, :);
AUC_plot_vis.ROI = categorical(AUC_plot_vis.ROI, rois_to_keep);
groupedData = varfun(@mean, AUC_plot_vis, 'InputVariables', 'AUC', 'GroupingVariables', 'ROI');
groupedData.sem_AUC = varfun(@(x) std(x)/sqrt(length(x)), AUC_plot_vis, 'InputVariables', 'AUC', 'GroupingVariables', 'ROI').Fun_AUC;
meanValues = groupedData.mean_AUC;
semValues = groupedData.sem_AUC;


ax2 = nexttile;
scatter(ax2, AUC_plot_vis.ROI, AUC_plot_vis.AUC, 50, AUC_plot_vis.z_score, 'filled', 'MarkerFaceAlpha', 0.4);
hold on
plot(ax2, unique(AUC_plot_vis.ROI), squeeze(mean_data_visual(condition_number,:)), '-k', 'LineWidth', 2, 'HandleVisibility','off')
% plot(ax2, unique(AUC_plot_vis.ROI), meanValues, '-','Color', 'k', 'DisplayName', 'Mean AUC', 'LineWidth', 2);
% 
% % Plot SEM as shaded area
% fill([1:length(unique(AUC_plot_vis.ROI)), fliplr(1:length(unique(AUC_plot_vis.ROI)))], [meanValues + semValues; flipud(meanValues - semValues)], 'k', ...
%     'FaceAlpha', 0.4, 'EdgeColor', 'none', 'DisplayName', 'SEM');

scatter(ax2, unique(AUC_plot_vis.ROI), meanValues, semValues*9000, 'MarkerFaceColor', 'k','MarkerFaceAlpha', 0.6, 'MarkerEdgeColor', 'none');

ax2.FontSize = 16;
axis square
ylabel('AUC')
title('Attend Visual', 'FontSize', 20);
% hold on
% yline(0.5,'-','Chance', 'FontSize', 14);
colormap(flipud(map_custom))
set(gca, 'TickDir', 'out');

% Set x-tick labels based on the filtered data
xticklabels(ax2, unique(AUC_plot_vis.ROI));
ax2.XGrid = 'on';
ax2.GridAlpha = 0.1; 
ax2.GridLineStyle = '-';


% Tactile context
tactile_filter = (AUC_data.Condition == condition) & (ismember(AUC_data.ROI, rois_to_keep) & AUC_data.Context == 'attend_tactile');
AUC_plot_tact = AUC_data(tactile_filter, :);
AUC_plot_tact.ROI = categorical(AUC_plot_tact.ROI, rois_to_keep);
groupedData = varfun(@mean, AUC_plot_tact, 'InputVariables', 'AUC', 'GroupingVariables', 'ROI');
groupedData.sem_AUC = varfun(@(x) std(x)/sqrt(length(x)), AUC_plot_tact, 'InputVariables', 'AUC', 'GroupingVariables', 'ROI').Fun_AUC;
meanValues = groupedData.mean_AUC;
semValues = groupedData.sem_AUC;

ax3 = nexttile;
scatter(ax3, AUC_plot_tact.ROI, AUC_plot_tact.AUC, 50, AUC_plot_tact.z_score, 'filled', 'MarkerFaceAlpha', 0.4);
hold on
plot(ax3, unique(AUC_plot_tact.ROI), squeeze(mean_data_tactile(condition_number,:)), '-k', 'LineWidth', 2)
% plot(ax3, unique(AUC_plot_tact.ROI), meanValues, '-','Color', 'k', 'DisplayName', 'Mean AUC', 'LineWidth', 2);

% Plot SEM as shaded area
% fill([1:length(unique(AUC_plot_tact.ROI)), fliplr(1:length(unique(AUC_plot_tact.ROI)))], [meanValues + semValues; flipud(meanValues - semValues)], 'k', ...
%    'FaceAlpha', 0.4, 'EdgeColor', 'none', 'DisplayName', 'SEM');

scatter(ax3, unique(AUC_plot_tact.ROI), meanValues, semValues*9000, 'MarkerFaceColor', 'k','MarkerFaceAlpha', 0.6, 'MarkerEdgeColor', 'none');
ax3.XGrid = 'on';
ax3.GridAlpha = 0.1; 
ax3.GridLineStyle = '-';

colormap(flipud(map_custom))
set(gca, 'TickDir', 'out');
colorbar;
title(colorbar, 'z score')
ax3.FontSize = 16;
axis square
ylabel('AUC')
title('Attend Tactile', 'FontSize', 20);
% hold on
% yline(0.5,'-','Chance', 'FontSize', 14);

% Set x-tick labels based on the filtered data
xticklabels(ax2, unique(AUC_plot_tact.ROI));

% Align color limits and y-limits
clim_loc = [min([ax1.CLim ax2.CLim]), max([ax1.CLim ax2.CLim])];
set(ax1, 'CLim', [-3 3])
set(ax2, 'CLim', [-3 3])
set(ax3, 'CLim', [-3 3])

set(ax1, 'YLim', [0.3 1])
set(ax2, 'YLim', [0.3 1])
set(ax3, 'YLim', [0.3 1])

axis(ax1, 'square')
axis(ax2, 'square')
axis(ax3, 'square')
set(gcf, 'Renderer', 'painters')

%% plot permutation condition
% for selected ROIs (ROI_interest) plot histogram of permuted results and a
% red dot (observed AUC) per session for all sessions in the list of
% context sessions.
ROI_interest = {'VISp', 'VISam', 'VISpm', 'VISal', 'VISrl', 'VISa', 'VISl', 'SSp-bfd', 'SSs'};
plotPermutationCondition(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 1, 'visual')
plotPermutationCondition(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 2, 'visual')
plotPermutationCondition(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 3, 'visual')
plotPermutationCondition(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 4, 'visual')
plotPermutationCondition(AUC_ROI_permuted_visual, AUC_ROI_visual, ROI_interest, region_acronyms, visual_sessions, 5, 'visual')

plotPermutationCondition(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 1, 'tactile')
plotPermutationCondition(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 2, 'tactile')
plotPermutationCondition(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 3, 'tactile')
plotPermutationCondition(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 4, 'tactile')
plotPermutationCondition(AUC_ROI_permuted_tactile, AUC_ROI_tactile, ROI_interest, region_acronyms, tactile_sessions, 5, 'tactile')

%% exclude ROIs from plotting
ROIs_exclude = {'FRP', 'PL', 'VISC', 'MOB', 'ACAd', 'AUDv', 'AUDpo','AUDd', 'SSs', 'TEa', 'VISpl', 'SSp-m', 'SSp-n', 'SSp-tr', 'VISpor'};
inds_exclude = zeros(1, length(ROIs_exclude));
for i = 1:length(inds_exclude)
    inds_exclude(i) = find(strcmp(region_acronyms, ROIs_exclude{i}));
end
ROIs_inds = setxor(1:length(region_acronyms), inds_exclude);
rois_to_keep = region_acronyms(ROIs_inds);
% filter per for conidtion to plot 
fig = figure('Name', 'Visual vs None');
fig.WindowState = 'maximized';
layout = tiledlayout(1,2);
filter_condition = (AUC_data.Condition == 'vis_vs_none') & (ismember(AUC_data.ROI, rois_to_keep));
AUC_plot = AUC_data(filter_condition, :);
grpandplot(AUC_plot,"AUC",yTitle='AUC',xFactor="ROI", tFactor="Context", cFactor = 'Mouse_ID', showBox = false, showXLine = true, parent = layout);
% axesHandles = findobj(fig, 'Type', 'axes');
% for i = 1:length(axesHandles)
%     axes(axesHandles(i));
%     yline(0.05)
% end
% set(axesHandles, 'YLim', [0, 0.1]);
axesHandles = findobj(fig, 'Type', 'axes');
set(axesHandles, 'YLim', [0.4 0.9]);
% set(axesHandles, 'DataAspectRatio', [1 1 1]);

% visual_filter = (AUC_plot.Context == 'attend_visual');
% visual_mean = groupsummary(AUC_plot(visual_filter, :), 'ROI', 'mean', 'z_score');
% tactile_filter = (AUC_plot.Context == 'attend_tactile');
% tactile_mean = groupsummary(AUC_plot(tactile_filter, :), 'ROI', 'mean', 'z_score');
% 
% hold on
% plot(axesHandles(1), 1:length(visual_mean.mean_z_score'), visual_mean.mean_z_score', 'ok-', 'MarkerFaceColor', 'k', 'MarkerEdgeColor', 'k', 'MarkerSize', 7);
% plot(axesHandles(2), 1:length(tactile_mean.mean_z_score'), tactile_mean.mean_z_score','ok-', 'MarkerFaceColor', 'k', 'MarkerEdgeColor', 'k', 'MarkerSize', 7);

%% another plot
ROIs_exclude = {'FRP', 'PL', 'VISC', 'MOB', 'ACAd', 'AUDv', 'AUDpo','AUDd', 'SSs', 'TEa', 'VISpl', 'SSp-m', 'SSp-n', 'SSp-tr', 'VISpor'};
inds_exclude = zeros(1, length(ROIs_exclude));
for i = 1:length(inds_exclude)
    inds_exclude(i) = find(strcmp(region_acronyms, ROIs_exclude{i}));
end
ROIs_inds = setxor(1:length(region_acronyms), inds_exclude);
rois_to_keep = region_acronyms(ROIs_inds);
% filter per for conidtion to plot 
fig = figure('Name', 'Visual vs None');
fig.WindowState = 'maximized';
layout = tiledlayout(1,2);
filter_condition = (AUC_data.Condition == 'vis_vs_none') & (ismember(AUC_data.ROI, rois_to_keep));
AUC_plot = AUC_data(filter_condition, :);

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
function [AUC_ROI_permuted, AUC_ROI] = runPermutation(analysis_folder, tactile_sessions, n_permutations, n_regions)
    AUC_ROI = zeros(length(tactile_sessions),5, n_regions);
    AUC_ROI_permuted = zeros(length(tactile_sessions), n_permutations, 5, n_regions);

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
        

        if isfield(opts, 'licks')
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
        vis_inds = intersect(find(strcmp(opts.stimulus, 'visual')), nolick_active);
        tact_inds = intersect(find(strcmp(opts.stimulus, 'somatosensory')), nolick_active);
        none_inds = intersect(find(strcmp(opts.stimulus, 'none')), nolick_active);
        ROI_selection = opts.region_acronyms;
        fprintf('Permutation start \n');
        tic;
        for roi = 1:length(ROI_selection)
            try
                vistact_dff = ROI_mat_dFF(vistact_inds, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                vis_dff = ROI_mat_dFF(vis_inds, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                none_dff = ROI_mat_dFF(none_inds, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                tact_dff = ROI_mat_dFF(tact_inds, :, opts.stimStartFrame:opts.stimStartFrame+round(0.5*opts.fps));
                AUC_ROI(session_i,1, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, tact_dff, vistact_dff);
                AUC_ROI(session_i,2, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, vis_dff, vistact_dff);
                AUC_ROI(session_i,3, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff, vistact_dff);
                AUC_ROI(session_i,4, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff, vis_dff);
                AUC_ROI(session_i,5, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, none_dff, tact_dff);
                for permutation_i = 1:n_permutations
                    [condition1_dff, condition2_dff] = permute_condition_dff(tact_dff, vistact_dff);
                    AUC_ROI_permuted(session_i, permutation_i, 1, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(vis_dff, vistact_dff);
                    AUC_ROI_permuted(session_i, permutation_i, 2, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff, vistact_dff);
                    AUC_ROI_permuted(session_i, permutation_i, 3, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff, vis_dff);
                    AUC_ROI_permuted(session_i, permutation_i, 4, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
                    [condition1_dff, condition2_dff] = permute_condition_dff(none_dff, tact_dff);
                    AUC_ROI_permuted(session_i, permutation_i, 5, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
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
function plotPermutationCondition(AUC_ROI_permuted, AUC_ROI, ROI_interest, region_acronyms, tactile_sessions, condition_number, context)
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