function plotLicksHist(opts, timeFromStimOnset, with_legend)
    if timeFromStimOnset == 0
        licks_stim = cellfun(@length, opts.licks);
    else
        try
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + timeFromStimOnset)), 1:length(opts.licks));
        catch
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.sending_stim) & (opts.licks{x} <=opts.trial_timing{x}.sending_stim + timeFromStimOnset)), 1:length(opts.licks));
        end
    end
    active_inds = intersect(find(opts.activeTrials), find(opts.imaged));
    licks_stim = licks_stim(active_inds);
    figure('Name', 'licks')
    plot(licks_stim, '-k')
    hold on
    if with_legend
        colors = [0 0 0
                  0.8 0.8 0.8
                  0.13, 0.54 0.13
                  0.41 0.54 0.41
                  1 0.64 0
                  1 0.89 0.76
                  0.57 0.43 0.85
                  1 0.88 1];
        inds = intersect(find(strcmp(opts.stimulus, 'none')&strcmp(opts.outcome, 'FA')),active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(1, :), 'MarkerEdgeColor', colors(1, :))
        hold on
        inds = intersect(find(strcmp(opts.stimulus, 'none')&strcmp(opts.outcome, 'CR')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(2, :), 'MarkerEdgeColor', colors(2, :))
        hold on

        inds = intersect(find(strcmp(opts.stimulus, 'visual')&strcmp(opts.outcome, 'H')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(3, :), 'MarkerEdgeColor', colors(3, :))
        hold on
        inds = intersect(find(strcmp(opts.stimulus, 'visual')&strcmp(opts.outcome, 'M')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(4, :), 'MarkerEdgeColor', colors(4, :))
        hold on

        inds = intersect(find(strcmp(opts.stimulus, 'visual_and_somatosensory')&strcmp(opts.outcome, 'H')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(5, :), 'MarkerEdgeColor', colors(5, :))
        hold on
        inds = intersect(find(strcmp(opts.stimulus, 'visual_and_somatosensory')&strcmp(opts.outcome, 'M')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(6, :), 'MarkerEdgeColor', colors(6,:))
        hold on

        inds = intersect(find(strcmp(opts.stimulus, 'somatosensory')&strcmp(opts.outcome, 'FA')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(7, :), 'MarkerEdgeColor', colors(7, :))
        hold on
        inds = intersect(find(strcmp(opts.stimulus, 'somatosensory')&strcmp(opts.outcome, 'CR')), active_inds);
        plot(inds,licks_stim(inds), 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', colors(8, :), 'MarkerEdgeColor', colors(8, :))
        hold on
        legend('','none-FA', 'none-CR', 'visual-H', 'visual-M', 'V+S-H', 'V+S-M', 'somato-FA', 'somato-CR')
    else
        plot(licks_stim, 'o', 'LineStyle', 'none', 'Marker', 'o', 'Markersize', 10, 'MarkerFaceColor', 'k', 'MarkerEdgeColor', 'k');
    end
    xlabel('Trial number')
    ylabel('Count')
    titletext = ['Lick counts ' num2str(timeFromStimOnset) 's from stim onset'];
    title(titletext)
    figure('Name', 'Histogram')
    histogram(licks_stim)
    xlabel('Number of licks for desired period')
    ylabel('Coount')
    title(titletext)
end