function plotMultiROIdFFPanel(ax, opts, ROI, dFF, figtitle, savemattitle)
    % This function plots average dFF across trials for region ROI and shades with SEM
    % ROI - cortical area acronym as used in Allen Atlas
    % dFF - 4D matrix: trials x time points x image size(1) x image size(2)
    colors = parula(length(ROI));
%     figure('Name', 'Mean dFF')
    for i = 1:length(ROI)
        tmp = zeros(size(dFF,1), size(dFF, 2));
        if isfield(opts, 'registered')
            registered = round(opts.registered, 4);
            mask = (registered == (find(strcmp(opts.region_acronyms, ROI{i}))*10000)/10000);
            for trial_i = 1:size(dFF, 1)
                for time_j = 1:size(dFF, 2)
                    frame = squeeze(dFF(trial_i, time_j, :, :));
                    tmp(trial_i, time_j) = nanmean(nonzeros(double(frame).*mask));
                end
            end
        end
        y = mean(tmp);
        x = (1:length(y))*(1/opts.fps)-opts.preStim; %time in min
        std_data = std(tmp);
        sem_data = std_data/sqrt(size(tmp,1));
        curve1 = y + sem_data;
        curve2 = y - sem_data;
        x2 = [x, fliplr(x)];
        inBetween = [curve1, fliplr(curve2)];
        fill(ax, x2, inBetween, colors(i,:), 'FaceAlpha',0.5);
        hold on;
        plot(ax, x, y, 'Color', colors(i,:), 'LineWidth', 2);
        hold on
        varname = genvarname(strrep(ROI{i},'-','_'));
        eval([varname ' = y;']);
        nTrials = size(dFF, 1);
        savematt = [savemattitle '_' ROI{i} '.mat'];
        save(savematt, varname, 'nTrials');
    end
%     ax = gca();
    ax.YAxis.Exponent = 0;
%     a = cellstr(num2str((ax.YTick*100)'));%convert y-axis values to percentage values
%     pct = char(ones(size(a,1),1)*'%');%create a vector of '%' signs
%     ax.YTickLabel = [char(a),pct];
%     xlabel('Time in s from stimulus onset')
%     ylabel('dFF')
    pbaspect([2 1 1])
    title([figtitle ' ' num2str(nTrials)])
end