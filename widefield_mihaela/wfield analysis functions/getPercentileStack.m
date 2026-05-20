function result = getPercentileStack(stack, percentile)
    chunkSize = 500; % Define your chunk size
    totalFrames = size(stack.Data.frames, 3);
    allFirstPercentiles = zeros(ceil(totalFrames / chunkSize), 1);
    
    % Calculate 1st percentile across all frames chunk by chunk
    for i = 1:chunkSize:totalFrames
        chunkEnd = min(i + chunkSize - 1, totalFrames);
        chunk = stack.Data.frames(:,:,i:chunkEnd);
        allFirstPercentiles(ceil(i / chunkSize)) = prctile(chunk(:), percentile); % Calculate 1st percentile for the chunk
    end
    
    % Now `allFirstPercentiles` contains the 1st percentile for each chunk
    
    % Calculate the 1st percentile across all frames from the chunk percentiles
    result = prctile(allFirstPercentiles, percentile);

end