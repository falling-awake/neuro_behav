function AUC_ROI = AUC_ROI_dFF_mean(opts, ROI, dff_condition1, dff_condition2)
    roi_ind = logical(strcmp(opts.region_acronyms, ROI));
    condition1_ROI = squeeze(dff_condition1(:, roi_ind, :));
    condition1_hist = zeros(1, size(condition1_ROI, 1));
    for i = 1:size(condition1_ROI, 1)
        condition1_hist(i) = mean(condition1_ROI(i, :));
    end
    condition2_ROI = squeeze(dff_condition2(:, roi_ind, :));
    condition2_hist = zeros(1, size(condition2_ROI, 1));
    for i = 1:size(condition2_ROI, 1)
        condition2_hist(i) = mean(condition2_ROI(i, :));
    end
    min_dFF = min([min(condition1_hist(:)), min(condition2_hist(:))]);
    max_dFF = max([max(condition1_hist(:)), max(condition2_hist(:))]);
    step = (max_dFF - min_dFF)/1000;
    threshold = min_dFF:step:max_dFF;
    pHit = zeros(1,length(threshold));
    pFA =  zeros(1,length(threshold));
    for t = 1:length(threshold)
        criterion = threshold(t);
        pHit(t) = sum(condition1_hist(:)>criterion)/size(condition1_hist, 2);
        pFA(t) = sum(condition2_hist(:)>criterion)/size(condition2_hist, 2);  
    end
    AUC_ROI = -trapz(pHit(:),pFA(:));
end