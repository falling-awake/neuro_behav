function plotROIdFF(opts, ROI, dFF, figtitle)
    % This function plots average dFF across trials for region ROI and shades with SEM
    % ROI - cortical area acronym as used in Allen Atlas
    % dFF - 4D matrix: trials x time points x image size(1) x image size(2)
    tmp = zeros(size(dFF,1), size(dFF, 2));
    if isfield(opts, 'registered')
        registered = round(opts.registered, 4);
        mask = (registered == (find(strcmp(opts.region_acronyms, ROI))*10000)/10000);
        for trial_i = 1:size(dFF, 1)
            for time_j = 1:size(dFF, 2)
                frame = squeeze(dFF(trial_i, time_j, :, :));
                tmp(trial_i, time_j) = nanmean(nonzeros(frame.*mask));
            end
        end
    figure('Name', ['Mean dFF for ' ROI])
    y = mean(tmp);
    x = (1:length(y))*(1/opts.fps)-opts.preStim; %time in min
    std_data = std(tmp);
    sem_data = std_data/sqrt(size(tmp,1));
    curve1 = y + sem_data;
    curve2 = y - sem_data;
    x2 = [x, fliplr(x)];
    inBetween = [curve1, fliplr(curve2)];
    fill(x2, inBetween, 'b', 'FaceAlpha',0.5);
    hold on;
    plot(x, y, 'b', 'LineWidth', 2);
    ax = gca();
    ax.YAxis.Exponent = 0;
    a = cellstr(num2str((ax.YTick*100)'));%convert y-axis values to percentage values
    pct = char(ones(size(a,1),1)*'%');%create a vector of '%' signs
    ax.YTickLabel = [char(a),pct];
    xlabel('Time in s from stimulus onset')
    ylabel('dFF')
    pbaspect([2 1 1])
    title(figtitle)
    end
end