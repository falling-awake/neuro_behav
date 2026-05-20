function reference = getReferenceTif(varargin)
    % idx - [indx start, indx end] - inds of frames in the memory mapped stack
    % by default it takes first 256 frames (first tif) and averages
    if nargin < 2
        error('Mandatory inputs: stack - memory mapped session; session_dir - fullpath to session recordings');
    end
    stack = varargin{1};
    session_dir = varargin{2};
    current_folder = fullfile(pwd);
    frames_per_tif = getNFramesPerTif(session_dir);
    if nargin < 3
        idx = [1 frames_per_tif];
        inds = cast([idx(1):idx(2)], 'uint8');
    else
        idx = varargin{3};
        inds = cast([idx(1):idx(2)], 'uint8');
    end
    reference = stack.Data.frames(:,:,inds);
    reference = nanmean(reference, 3);
    cd(current_folder)
end