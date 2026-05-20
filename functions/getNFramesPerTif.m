function number_of_frames_per_tif = getNFramesPerTif(session_dir)
    current_folder = fullfile(pwd);
    cd(session_dir)
    tif_files = dir('*.tif');
    shapes = zeros(1,3);
    first_tif = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
    number_of_frames_per_tif = size(first_tif, 3);
    cd(current_folder)
end