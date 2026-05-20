function ccf_selection = ccf_regions_subset(ccf_regions, selection)
    selection_idx = zeros(1,length(selection));
    selection_count = 1;
    ccf_selection = struct();
    fieldNames = fieldnames(ccf_regions);
    for i = 1:length(fieldNames)
        ccf_selection.(fieldNames{i}) = [];
    end
    for i=1:length(ccf_regions)
        if any(strcmp(selection, ccf_regions(i).acronym))
            selection_idx(selection_count) = i;
            selection_count = selection_count + 1;
        end    
    end
    for i = 1:length(selection_idx)
        idx = selection_idx(i);
        ccf_selection(i) = ccf_regions(idx);
    end
end