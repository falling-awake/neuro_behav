function AUC_ROI = AUC_ROI_dFF(opts, ROI, dff_condition1, dff_condition2)
    condition1_ROI = ROIdFF(opts, ROI, dff_condition1);
    condition1_hist = zeros(1, size(condition1_ROI, 1));
    for i = 1:size(condition1_ROI)
        condition1_hist(i) = mean(condition1_ROI(i, :));
    end
    condition2_ROI = ROIdFF(opts, ROI, dff_condition2);
    condition2_hist = zeros(1, size(condition2_ROI, 1));
    for i = 1:size(condition2_ROI)
        condition2_hist(i) = mean(condition2_ROI(i, :));
    end
    min_dFF = min([min(condition1_hist(:)), min(condition2_hist(:))]);
    max_dFF = max([max(condition1_hist(:)), max(condition2_hist(:))]);
    threshold = min_dFF:0.001:max_dFF;
    pHit = zeros(1,length(threshold));
    pFA =  zeros(1,length(threshold));
    for t = 1:length(threshold)
        criterion = threshold(t);
        pHit(t) = sum(condition1_hist(:)>criterion)/size(condition1_hist, 2);
        pFA(t) = sum(condition2_hist(:)>criterion)/size(condition2_hist, 2);  
    end
    AUC_ROI = -trapz(pFA(:),pHit(:));
end