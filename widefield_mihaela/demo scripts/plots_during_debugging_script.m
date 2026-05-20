%% Debug in calculateMovingFZero
%% Plot average F vs F0 (average across the image, plot time-serires)
F = squeeze(mean(stack.Data.frames, [1,2], 'omitnan'))';
F0 = squeeze(mean(f_zero_upsampled, [1,2], 'omitnan'))';
fig = figure('Name', 'F vs F0 across the recording');
fig.WindowState = 'maximized';
plot(1:length(F), F, 'b-', 'LineWidth',1);
hold on
plot(1:length(F0), F0, 'g-', 'LineWidth', 1);
legend({'F', 'F0'});
xlabel('Frame number');
ylabel('Fluorescence levles (F)');
title('Fluorescence (F) time-source');
%% Plot average frame and select ROI
fig = figure('Name', 'Reference');
fig.WindowState = 'maximized';
F_avg = squeeze(mean(stack.Data.frames, 3, 'omitnan'));
imagesc(F_avg)
daspect([1 1 1]);
axis off
[~, roi_rectout] = imcrop;
%% Plot selected ROI and F vs F0 from ROI
fig = figure('Name', 'F vs F0 from ROI');
fig.WindowState = 'maximized';
subplot(1,4,1)
imagesc(F_avg)
daspect([1 1 1]);
axis off
hold on
rectangle('Position', roi_rectout);
title('ROI');

subplot(1,4, [2,3,4])
F_roi = squeeze(mean(stack.Data.frames(round(roi_rectout(2)):round(roi_rectout(2)+roi_rectout(4)), round(roi_rectout(1)):round(roi_rectout(1)+roi_rectout(3)), :), [1,2], 'omitnan'))';
F0_roi = squeeze(mean(f_zero_upsampled(round(roi_rectout(2)):round(roi_rectout(2)+roi_rectout(4)), round(roi_rectout(1)):round(roi_rectout(1)+roi_rectout(3)), :), [1,2], 'omitnan'))';
plot(1:length(F_roi), F_roi, 'b-', 'LineWidth',1);
hold on
plot(1:length(F0_roi), F0_roi, 'g-', 'LineWidth',1);
legend({'F', 'F0'});
xlabel('Frame number')
ylabel('Fluoresence levels')
title('F vs F0 for selected ROI')
%% Plot selected ROI and F histogram
fig = figure('Name', 'Histogram of F of ROI');
fig.WindowState = 'maximized';
subplot(1,4,1);
imagesc(F_avg);
daspect([1 1 1]);
axis off
hold on 
rectangle('Position', roi_rectout);
title('ROI');

subplot(1,4, [2,3,4]);
histogram(F0_roi, 'Normalization', 'probability');
hold on
xline(prctile(F_roi, 7), '-', {'P7'}); % you can add more percentiles
xlabel('Fluorescence level');
ylabel('Probability')
title('F0 over time for ROI')

%% plot average dFF frame 
dFF_avg = squeeze(mean(dFF, 3, 'omitnan'));
atlas = load('E:\data\analysis\240119_LV002__1P_VO\registered_map.mat');
registered = atlas.registered;
outline = registered;
outline(find(outline)) = 1;
rectout = cropByBrainMask(outline);
outline_cropped = imcrop(outline, rectout);
registered_cropped = imcrop(registered, rectout);
outline_map = round(diff(registered_cropped), 1);
inds = find(outline_map);
inds_zero = find(outline_map == 0);
outline_map(inds) = 0;
outline_map(inds_zero) = 1;
outline_map(end+1,:) = 1;

fig = figure('Name', 'Average dFF frame');
fig.WindowState = 'maximized';
imagesc(dFF_avg.*outline_cropped.*outline_map);
daspect([1 1 1]);
colorbar
axis off
cmap = colormap_BlueWhiteRed();
clim([-0.1 0.1])
title('Average dFF frame')
clim([-0.1 0.1])

%% plot histogram of dFF across the session
avg_dFF = squeeze(mean(dFF, [1,2], 'omitnan'))';
fig = figure('Name', 'dFF histogram');
fig.WindowState = 'maximized';
histogram(avg_dFF, 'Normalization','probability');
xlabel('dFF values');
ylabel('Probability');
title('Histogram of dFF (by averaging across each frame)')
%% plot histogram of dFF across the session (no averaging across pixels in frame)
dFF_signal = dFF(:)';
fig = figure('Name', 'dFF hisotgram');
fig.WindowState = 'maximized';
histogram(dFF_signal, 'Normalization', 'probability');
xlabel('dFF values');
ylabel('Probability');
title('Histogram of dFF values across the recording');
%% plot histogram of dFF for brain pixels only
dFF_v2 = bsxfun(@times, dFF, cast(outline_cropped, 'like', dFF));
dFF_signal = dFF_v2(:);
%%
fig = figure('Name', 'dFF across the session brain pixels');
fig.WindowState = 'maximized';
histogram(dFF_signal, 'Normalization', 'probability');
xlabel('dFF values');
ylabel('Probability');
title('Histogram of dFF values of brain pixels across the recording');



