function X_lagged = createLaggedDesignMatrix(X, lags, samplingRate)
    % lags - cell array of values in seconds
    n_predictors = size(X,2);
%     size_X_lagged = size(X,2)+cell2mat(lags);
    X_lagged = [];
    for predictor = 1:n_predictors
        pred_i = X(:, predictor);
        l = unique(round(lags{predictor}*samplingRate));
        pred_lagged = cell2mat(arrayfun(@(i) circshift(pred_i,l(i)), 1:length(l), 'UniformOutput', false));
        X_lagged = [X_lagged, pred_lagged];
    end 
end