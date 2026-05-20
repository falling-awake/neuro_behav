function immunoMijiInstall(fijiAppPath)

% Install imageScience for the affine transform https://imagej.net/libs/imagescience 

% Matching post-hoc immuno slices to in-vivo stacks
% Need to first add mij.jar and ij*.jar to ...MATLAB\R2020a\java\jar\
% mij.jar from https://uk.mathworks.com/matlabcentral/fileexchange/47545-mij-running-imagej-and-fiji-within-matlab
% ij*.jar from ...\fiji-win64\Fiji.app\jars
% Also add ...\fiji-win64\Fiji.app\scripts to matlab path
% See http://bigwww.epfl.ch/sage/soft/mij/ for MIJ commands

arguments
   fijiAppPath = uigetdir('', 'Please select Fiji.app folder:') 
end

mr = matlabroot;
matlabJavaFolder = fullfile(mr, 'java', 'jar');

DIRS = setDirectories;
mijFile = fullfile(DIRS.localdir_iMag_neural_behav, 'helpers', 'mij', 'mij.jar');
fijiJarPath = fullfile(fijiAppPath, 'jars');
fijiJars = dir(fijiJarPath);
ijFiles = {};
for fName = {fijiJars.name}
    [idx, matchedName] = regexp(fName, regexptranslate('wildcard', 'ij*jar'), 'start', 'match');
    if ~isempty(idx{1}) && idx{1} == 1
        ijFiles{end+1} = matchedName{1}{1};
    end
end

ijPaths = fullfile(fijiJarPath, ijFiles');

fprintf('Copying necessary files...')
cellfun(@(x) copyfile(x, matlabJavaFolder), ijPaths)
copyfile(mijFile, matlabJavaFolder)
disp('done')
fprintf('Adding Fiji to search path...')
addpath(genpath(fullfile(fijiAppPath, 'scripts')))
savepath
disp('done')

disp('Install finished.')

end