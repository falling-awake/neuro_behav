root_folder = mfilename('fullpath');
if contains(root_folder,'LiveEditorEvaluationHelper')
    root_folder = matlab.desktop.editor.getActiveFilename;
end
disp(root_folder);
addpath(genpath(fileparts(root_folder)))
%
computer = 'bkrunch2';
%
if strcmp(computer, 'bkrunch2')
    path_to_dataframe = uigetdir('E:\data\analysis\');
else
    path_to_dataframe = uigetdir('J:\data\analysis\');
end
% dataframe prepared with a python script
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
opts.fps = double(opts.fps);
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
%% tactile calculation
baseline_range = [-1.6 -0.6];
vs_hit = loadTrials(opts, 'visual_and_somatosensory','H');
vs_hit_dFF = calculateDFF(vs_hit, baseline_range, opts, false);
vs_hit_dFF = vs_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
s_hit = loadTrials(opts, 'somatosensory','H');
s_hit_dFF = calculateDFF(s_hit, baseline_range, opts, false);
s_hit_dFF = s_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
sensory_map = squeeze(nanmean(vs_hit_dFF)) - squeeze(nanmean(s_hit_dFF));
%% visual calculation
baseline_range = [-1.6 -0.6];
vs_hit = loadTrials(opts, 'visual_and_somatosensory','H');
vs_hit_dFF = calculateDFF(vs_hit, baseline_range, opts, false);
vs_hit_dFF = vs_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
v_hit = loadTrials(opts, 'visual','H');
v_hit_dFF = calculateDFF(v_hit, baseline_range, opts, true);
v_hit_dFF = v_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
sensory_map = squeeze(nanmean(vs_hit_dFF)) - squeeze(nanmean(v_hit_dFF));
%%
saveIt=1;
if saveIt
    movie_dir = 'E:\data\user\Mihaela\fromMihaela\movies';
    if ~isfolder(movie_dir)
        mkdir(movie_dir);
    end
    movie_name =[movie_dir,'\230202_MG014_tactile_map.avi'];
    
    v= VideoWriter(movie_name,'Motion JPEG AVI' );
    v.FrameRate=opts.fps/4;
    
    %         writeVideo(v,mov);
    %         close(v);
end
%%
% mask=double(mask);
recording_folder = uigetdir('E:\data\1photon\raw\');
cd(recording_folder);
tif_files = dir('*.tif');
reference = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
reference = nanmean(reference, 3);
%%
images = sensory_map;
% skull = squeeze(nanmean(images));
skull = reference;
skull_masked = rot90(skull.*opts.outline.*opts.outline_map, -1);
skull_masked = (skull_masked-min(skull_masked(:)))./(max(skull_masked(:))-min(skull_masked(:)));
[~, rectout] = imcrop(skull_masked);
%%
skull_masked = skull_masked(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
sizeZ = size(images, 1);
images_list = zeros([sizeZ, sizeX, sizeY]);
imagesToDisplay = zeros(size(images));
for i = 1:size(imagesToDisplay,1)
    im = squeeze(images(i, :, :));
    imagesToDisplay(i, :, :) = rot90(im.*opts.outline.*opts.outline_map, -1);
end

for i = 1:sizeZ
    images_list(i, :,:) = imagesToDisplay(i, round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
end
%%
f=figure;
clims = [-0.05,0.05];
open(v);
for i=1:size(images_list,1)
    
%     imshow(avg_masked,clim);
    imshow(skull_masked);
    hold on;
    green = cat(3, zeros(size(skull_masked)), ones(size(skull_masked)), zeros(size(skull_masked)));
    h=imshow(green);
    text(10,10,[num2str(i*1/opts.fps-opts.preStim) 's'], 'Color', 'g');
    hold off;
    F=squeeze(images_list(i,:,:));
%     F_masked = mask.*F;
%     F_masked=F_masked';
    %imshow(F_masked,clim);
    set(h, 'AlphaData',F./0.01);
    
    frame = getframe;
    writeVideo(v,frame);
    
    
end

close(v);




