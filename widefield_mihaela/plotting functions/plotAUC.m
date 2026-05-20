function AUC_matrix = plotAUC(opts, ROI, AUC_values, figtitle)
    % This function plots average dFF across trials for region ROI and shades with SEM
    % ROI - cortical area acronym as used in Allen Atlas
    % dFF - 4D matrix: trials x time points x image size(1) x image size(2)
    if isfield(opts, 'registered')
        registered = round(opts.registered, 4);
        AUC_matrix = zeros(size(registered, 1), size(registered, 2));
        for roi = 1:length(ROI)
            mask = (registered == (find(strcmp(opts.region_acronyms, ROI{roi}))*10000)/10000);
            inds = find(mask);
            AUC_matrix(inds) = AUC_values(roi);
        end
    rectout = cropByBrainMask(opts.outline);
    AUC_matrix = AUC_matrix(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
    AUC_matrix = rot90(AUC_matrix, -1);
    imagesc(AUC_matrix);
    colorbar
    daspect([1 1 1])
    title(figtitle)
    end
end