function percentile = calculatePercentile(opts, p)
    dataType = 'single'; % Data type
    numFrames = dimensions(3);
    chunkSize = 1000; % Number of frames to process at a time, adjust based on memory
    numChunks = ceil(numFrames / chunkSize);
    percentileValues = zeros(dimensions(1), dimensions(2), numChunks, dataType);
    
    for i = 1:numChunks
        startFrame = (i-1) * chunkSize + 1;
        endFrame = min(i * chunkSize, numFrames);
        currentChunk = stack.Data.frames(:,:,startFrame:endFrame); % Load current chunk
        
        % Calculate the 8th percentile for the current chunk
        percentileValues(:,:,i) = prctile(currentChunk, 8, 3); % Note: Adjust if memory issues arise
    end
    
    % Combine the chunk-wise 8th percentiles into a final result
    % This simplistic approach might need refinement based on your specific needs
    finalPercentileImage = prctile(percentileValues, 8, 3);
end