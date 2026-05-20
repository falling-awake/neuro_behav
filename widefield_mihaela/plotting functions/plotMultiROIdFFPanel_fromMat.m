function plotMultiROIdFFPanel_fromMat(ax, opts, matData, condition_inds, ROI_inds, figtitle)
    % This function plots average dFF across trials for region ROI and shades with SEM
    % ROI - cortical area acronym as used in Allen Atlas list
    % dFF - 3D matrix trials by regions by time
    colors = distinguishable_colors(length(ROI_inds));
%     figure('Name', 'Mean dFF')
    for ROI_i = 1:length(ROI_inds)
        roi_data = squeeze(matData(condition_inds, ROI_inds(ROI_i), :)); 
        y = mean(roi_data);
        x = (1:length(y))*(1/opts.fps)-opts.preStim; %time in min
        std_data = std(roi_data);
        sem_data = std_data/sqrt(size(roi_data,1));
        curve1 = y + sem_data;
        curve2 = y - sem_data;
        x2 = [x, fliplr(x)];
        inBetween = [curve1, fliplr(curve2)];
        fill(ax, x2, inBetween, colors(ROI_i,:), 'FaceAlpha',0.5);
        hold on;
        plot(ax, x, y, 'Color', colors(ROI_i,:), 'LineWidth', 2);
        hold on
%         xline(-1.8);
%         hold on
%         xline(-0.8);
        xlabel('Time (s)');
    end
%     ax = gca();
    ax.YAxis.Exponent = 0;
%     a = cellstr(num2str((ax.YTick*100)'));%convert y-axis values to percentage values
%     pct = char(ones(size(a,1),1)*'%');%create a vector of '%' signs
%     ax.YTickLabel = [char(a),pct];
%     xlabel('Time in s from stimulus onset')
%     ylabel('dFF')
    pbaspect([2 1 1])
    title([figtitle ' ' num2str(length(condition_inds))])
end