function ImmunoMatchingMIJI(vivoStackPath, immunoStackPath, options)
%IMMUNOMATCHINGMIJI
%
% See immunoMijiInstall for further details on MIJI and installation
% requirements/instructions.
%
% Improvements for later:
% - Split some sections into smaller subfunctions.
% - Better formatting and commenting.

% To do:
% - Correct naming conventions for files, following anaesthetised stack
% name

arguments
    vivoStackPath char = []
    immunoStackPath char = []
    options.transformInFiji logical = 1
    options.cropImmunoStack logical = 1
    options.shearImmunoStack logical = 1
end

%% Further argument validation for if no inputs are provided
if isempty(vivoStackPath)
    [f1, p1] = uigetfile('*.tif*', 'Select in-vivo stack');
    vivoStackPath = fullfile(p1,f1);
end
if isempty(immunoStackPath)
    [f2, dirImmuno] = uigetfile({'*.czi';'*.tif*'}, 'Select immuno stack');
    immunoStackPath = fullfile(dirImmuno,f2);
end
[dirImmuno, baseImmunoFname, ~] = fileparts(immunoStackPath);
[dirVivo, baseVivoFname, ~] = fileparts(vivoStackPath);

%% Close any old imageJ connections and open a new one

try MIJ.closeAllWindows; MIJ.exit; catch; end

% Open Fiji
% If the "ImageJ" window is too small, set "GUI scale" in the
% Edit>Options>Appearance dialog to a value greater then 1.0.

mr = matlabroot;
matlabJavaFolder = fullfile(mr, 'java', 'jar');
javaaddpath(fullfile(matlabJavaFolder, 'mij.jar'));

matlabJavaData = dir(matlabJavaFolder);
for fName = {matlabJavaData.name}
    [idx, matchedName] = regexp(fName, regexptranslate('wildcard', 'ij*jar'), 'start', 'match');
    if ~isempty(idx{1}) && idx{1} == 1
        javaaddpath(fullfile(matlabJavaFolder, matchedName{1}{1}));
    end
end

Miji;
IJ = ij.IJ();
% opener = ij.io.Opener();
% opener.openImage(fileInVivo).show();
% MIJ.run('Open...', sprintf('path=["%s")', vivoStackPath));


%% Open the anaesthetised and immuno stacks in imageJ

IJ.openImage(vivoStackPath).show();
fnameInVivoIJ = MIJ.getCurrentTitle;
fnameInVivo = char(fnameInVivoIJ);
MIJ.run("Set Scale...", "distance=0 known=0 unit=pixel");

% MIJ.run('Open...', sprintf('path=["%s")', immunoStackPath));
% IJ.openImage(immunoStackPath).show(); % Required before, seems to run
% without now.
% IJ.openImage(immunoStackPath);

transformToLoad = fullfile(dirImmuno, sprintf('%s_Transformed_uncropped_%s.tif', baseVivoFname, baseImmunoFname));
transformToLoad = strrep(transformToLoad,'\','/');
if isfile(transformToLoad)
    toLoad = questdlg('Load a transformed immuno stack?');
    transformLoaded = strcmpi(toLoad, 'Yes');
else
    transformLoaded = 0;
end

if  transformLoaded
    immunoInfoPath = fullfile(dirImmuno, sprintf('%s_fileInfo.txt', baseImmunoFname));
    if ~isfile(immunoInfoPath)
        error('Cannot proceed with loading transform if original metadata file is absent.')
    end
    IJ.openImage(transformToLoad).show();
    fnameImmuno = char(MIJ.getCurrentTitle);
else
    % Currently hard coded as series 2
    % try
    MIJ.run("Bio-Formats Importer", sprintf('open=[%s] autoscale color_mode=Default rois_import=[ROI manager] view=Hyperstack stack_order=XYCZT series_%d',  replace(immunoStackPath, '\','/'), 2));
    % catch
    %     MIJ.run("Bio-Formats Importer", sprintf('open=[%s] autoscale color_mode=Default rois_import=[ROI manager] view=Hyperstack stack_order=XYCZT series_1',  replace(immunoStackPath, '\','/')));
    % end

    fnameImmunoIJ = MIJ.getCurrentTitle;
    fnameImmuno = char(fnameImmunoIJ);
    immunoInfoPath = extractImageInfo(MIJ, IJ, fnameImmuno, immunoStackPath);
end
MIJ.run("Set Scale...", "distance=0 known=0 unit=pixel");


MIJ.run('Clear Results');
IJ.runMacro('setTool("multipoint");');
% Shift-a to clear all points

% Now do the matching. Select at least 4 corresponding points, in same
% sequence between the 2 images
continueRegistering = 1;
Tcumulative = eye(4); % If doing multiple rounds of transformation, accumulate and store in this

%% Fetch image details from image info



immunoInfo = fetchImageDetails(immunoInfoPath, {'nChans','width','height','depth', 'resolution', 'series'});

if immunoInfo.series > 1
    % Divide the resolution by the loss for the current series.
    % Assuming at the moment that it will always stay the same - DMJ.
    immunoInfo.resolutionXY = immunoInfo.resolutionXY / floor(immunoInfo.series^2 / 2);
end


%% Begin alignment
if ~transformLoaded
    % Start tracking user inputs
    MIJ.run('Record...');

    while continueRegistering

        answer = questdlg('Click OK when ready to proceed. No direct edits through imageJ after this. E.g. transformation/rotation.', 'Click when ready', 'Ok', 'Ok');

        % Load and apply the transform file before continuing with point
        % selection.
        if strcmpi(answer, 'Load transform')
            [tFile, tPath] = uigetfile('*.txt', 'Select transform file');
            IJ.runMacro(['selectWindow("' fnameImmuno '");']);
            str1 = ['run("TransformJ Affine", "matrix=[',fullfile(tPath, tFile),'] interpolation=Linear background=0.0 adjust");'];
            str1 = strrep(str1,'\','/');
            IJ.runMacro(str1);
            fnameImmunoNew = char(MIJ.getCurrentTitle);
            IJ.runMacro(['selectWindow("' fnameImmuno '");']);
            IJ.run("Close");
            fnameImmuno = fnameImmunoNew;
            uiwait(msgbox('Click OK when ready to proceed. No direct edits through imageJ after this. E.g. transformation/rotation.', 'Click when ready', 'Ok'));
        end


        %Fetch in vivo selection information
        [ResultsInVivo, axesVivo] = fetchSelectedCoords(MIJ, IJ, fnameInVivo);

        %Fetch immuno selection information
        [ResultsImmuno, axesImmuno] = fetchSelectedCoords(MIJ, IJ, fnameImmuno);

        % XYZ location is identified above
        PointsInVivo = ResultsInVivo(:,axesVivo);
        PointsImmuno = ResultsImmuno(:,axesImmuno);

        % Centre both groups of points
        PointsInVivo = PointsInVivo-repmat(mean(PointsInVivo,1),[size(PointsInVivo,1),1]);
        PointsImmuno = PointsImmuno -repmat(mean(PointsImmuno,1),[size(PointsImmuno,1),1]);

        % Check for number of points being equal in the two selections
        if size(PointsInVivo,1)~=size(PointsImmuno,1)
            uiwait(msgbox('Unequal point selection, revise'));
            continueRegistering = 1;
        else
            % Calculate transformation matrix
            [regParams,Bfit,ErrorStats] = absor(PointsImmuno',PointsInVivo'); % from immuno to 2p
            T = regParams.M'; % Update the matrix
            tform = affine3d(T);

            if options.transformInFiji
                % can directly transform in imageJ using this, and it will
                % transform all the immuno chanels.
                Tprime = T';
                save(fullfile(dirImmuno,'T.txt'), 'Tprime', '-ASCII');
                IJ.runMacro(['selectWindow("' fnameImmuno '");']);
                str1 = ['run("TransformJ Affine", "matrix=[',fullfile(dirImmuno,'T.txt'),'] interpolation=Linear background=0.0 adjust");'];
                str1 = strrep(str1,'\','/');
                IJ.runMacro(str1);
            else % transform in Matlab
                fprintf('Loading immuno stack into Matlab\n')
                ImgImmuno = MIJ.getImage(fnameImmuno);
                ImmunoDataTemp = ImgImmuno(:,:,immunoInfo.nChans:immunoInfo.nChans:end);% Last channel is GCaMP

                % Apply transform to immuno stacks
                fprintf('Performing transform\n')
                ImmunoTformed = imwarp(ImmunoDataTemp,tform);
                fprintf('Displaying image in FIJI\n')
                MIJ.createImage(ImmunoTformed)
            end
            fnameImmunoTformedIJ = MIJ.getCurrentTitle;
            fnameImmunoTformed = char(fnameImmunoTformedIJ);
            %%% Explore corresponding points
            % % %         % Select point tool
            % % %         IJ.runMacro('setTool("point");');
            % % %         figure('Position',[1160 590  115  45]); % GUI to break the loop when done
            % % %         H = uicontrol('Style', 'PushButton', ...
            % % %             'String', 'Done', ...
            % % %             'Callback', 'delete(gcbf)');
            % % %
            % % %         while (ishandle(H))
            % % %             fnameIJ = MIJ.getCurrentTitle;
            % % %             if fnameIJ == fnameInVivoIJ
            % % %                 % Get points coordinates
            % % %                 MIJ.run('Clear Results');
            % % %                 IJ.runMacro('Measure');
            % % %                 ResultsInVivo=MIJ.getResultsTable;
            % % %                 PointsInVivo = ResultsInVivo(:,[Xloc_iv Yloc_iv Zloc_iv]);
            % % %                 % PointsImmuno = ResultsImmuno(:,[Xloc_im Yloc_im Zloc_im]);
            % % %                 % MIJ.run("Select None");
            % % %                 tforminv = invert(tform);
            % % %                 PointsImmunoTransformed = transformPointsForward(tforminv,PointsInVivo);
            % % %                 if ~isempty(PointsImmunoTransformed) && PointsImmunoTransformed~=ptsOld
            % % %                     X = PointsImmunoTransformed(1); Y = PointsImmunoTransformed(2);Z = PointsImmunoTransformed(3);
            % % %                     % Select the ImmunoTransformed window and draw the corresponding point
            % % %                     str1 = ['selectWindow("' fnameImmunoTformedIJ '");'];
            % % %                     IJ.runMacro(str1);
            % % %                     str1 = ['setSlice(', num2str(Z), ');'];
            % % %                     IJ.runMacro(str1);
            % % %                     str1 = ['makePoint(', num2str(X), ', ', num2str(Y), ');'];
            % % %                     IJ.runMacro(str1);
            % % %                     ptsOld = PointsImmunoTransformed;
            % % %                     str1 = ['selectWindow("' fnameInVivoIJ '");']; % go back to the original image
            % % %                     IJ.runMacro(str1);
            % % %                 end
            % % %
            % % %             elseif fnameIJ == fnameImmunoTformedIJ
            % % %                 %
            % % %             end
            % % %             pause(0.5);
            % % %
            % % %         end


            %         inp = input('Accept and do another round (a), Reject and repeat (r), Finalise (f):','s');
            if strcmp(fnameImmunoTformed, fnameImmuno)
                imageJFault = questdlg('ImageJ error detected, would you like to transform in matlab:', 'Error','Yes', 'No', 'Yes');
                if strcmp(imageJFault, 'Yes')
                    fprintf('Loading immuno stack into Matlab\n')
                    ImgImmuno = MIJ.getImage(fnameImmuno);
                    ImmunoDataTemp = ImgImmuno(:,:,immunoInfo.nChans:immunoInfo.nChans:end);% Last channel is GCaMP

                    % Apply transform to immuno stacks
                    fprintf('Performing transform\n')
                    ImmunoTformed = imwarp(ImmunoDataTemp,tform);
                    fprintf('Displaying image in FIJI\n')
                    MIJ.createImage(ImmunoTformed)
                    fnameImmunoTformedIJ = MIJ.getCurrentTitle;
                    fnameImmunoTformed = char(fnameImmunoTformedIJ);
                end
            end

            inp = questdlg('Would you like to continue transforming:', 'Keep going?', 'Another round', 'Reject and repeat', 'Finalise', 'Another round');

            if strcmp(inp, 'Another round')
                continueRegistering = 1;
                Tcumulative = Tcumulative*T;
                if options.transformInFiji
                    str1 = ['selectWindow("' fnameImmuno '");']; IJ.runMacro(str1);
                    IJ.run("Close");
                else
                    % %                 immunoInfo.nChans = 1;
                end
                fnameImmuno = fnameImmunoTformed;
            elseif strcmp(inp, 'Reject and repeat') || isempty(inp)

                IJ.runMacro(['selectWindow("' fnameImmunoTformed '");']);
                IJ.run("Close");
                IJ.runMacro(['selectWindow("' fnameImmuno '");']);
                MIJ.run("Select None");
                IJ.runMacro(['selectWindow("' fnameInVivo '");']);
                MIJ.run("Select None");
                Tcumulative = eye(4); continueRegistering = 1;

            elseif strcmp(inp, 'Finalise')
                Tcumulative = Tcumulative*T;
                continueRegistering = 0;
                IJ.runMacro(['selectWindow("' fnameImmuno '");']);
                IJ.run("Close");
                fnameImmuno = fnameImmunoTformed;
            end
        end % if size(PointsInVivo,1)~=size(PointsImmuno,1)
    end

    % Final transform accepted. Save it
    fullTransformPath = fullfile(dirImmuno, sprintf('%s_%s_Tfull.txt', baseImmunoFname, datestr(now, 'ddmmyyyy_HHMMSS')));
    save(fullTransformPath, 'Tcumulative', '-ASCII');

    % Save the tiff as well
    IJ.runMacro(['selectWindow("' fnameImmuno '");']);
    fnamesave = fullfile(dirImmuno, sprintf('%s_Transformed_uncropped_%s.tif', baseVivoFname, baseImmunoFname));
    fnamesave = strrep(fnamesave,'\','/');
    IJ.runMacro(['saveAs("Tiff", "' fnamesave '");']);

    fnameImmuno = char(MIJ.getCurrentTitle);

    if ~options.transformInFiji
        % Load Immuno stack into Matlab
        fprintf('Loading immuno stack into Matlab\n')
        ImgImmuno = MIJ.getImage(fnameImmunoIJ);
        for chan = 1:immunoInfo.nChans
            ImmunoData{chan} = ImgImmuno(:,:,chan:4:end);
        end

        % Apply transform to immuno stacks
        tform = affine3d(Tcumulative);
        for chan = 1:immunoInfo.nChans
            fprintf('Calculating transform\n')
            ImmunoTformed = imwarp(ImmunoData{chan},tform);
            fprintf('Displaying image in FIJI\n')
            MIJ.createImage(ImmunoTformed)
            str1 = ['rename("TformedChan' num2str(chan) '");']; IJ.runMacro(str1);
        end

        % Put into combined stack
        fprintf('Merge channels\n')
        MIJ.run("Merge Channels...", "c1=[TformedChan1] c2=[TformedChan2] c3=[TformedChan3] c4=[TformedChan4]");
        IJ.runMacro('Stack.setDisplayMode("grayscale");');
    end

end

%% Cropping
if options.cropImmunoStack
    % Ask user to crop immuno transformed image
    % before proceeding, else could take up too much memory
    % % fprintf('Recommended: Crop the original Immuno image aroudn the relevant area using the imageJ rectangle selection and Image>Crop\n')
    IJ.runMacro('setTool("multipoint");');
    uiwait(msgbox('Select the centre of matching planes in the immuno and anaesthetised stacks as a first guess for cropping:'));

    % Fetch images from both the transformed and the anaesthetised zstacks
    %Fetch in vivo selection information
    [ResultsInVivo, axesVivo] = fetchSelectedCoords(MIJ, IJ, fnameInVivo);

    %Fetch immuno selection information
    [ResultsImmuno, axesImmuno] = fetchSelectedCoords(MIJ, IJ, fnameImmuno);

    % XYZ location is identified above
    planeInVivo = ResultsInVivo(1,axesVivo(3));
    guessImmuno = ResultsImmuno(1,axesImmuno);

    % Fetch an example plane from the anaesthetised zstack
    IJ.runMacro(['selectWindow("' fnameImmuno '");']);
    MIJ.run("Make Substack...", sprintf("channels=%d slices=%d", immunoInfo.nChans, guessImmuno(3)));
    MIJ.run("RGB Color");
    immunoCropBasePath = fullfile(dirImmuno, sprintf('%s_crop_example.png', baseImmunoFname));
    immunoCropBasePath = replace(immunoCropBasePath, '\', '\\');
    IJ.runMacro(sprintf('saveAs("PNG", "%s")', immunoCropBasePath));
    IJ.run("Close");

    % Fetch an example plane from the immuno stack
    IJ.runMacro(['selectWindow("' fnameInVivo '");']);
    MIJ.run("Make Substack...", sprintf("  slices=%d", planeInVivo));
    MIJ.run("RGB Color");
    vivoCropBasePath = fullfile(dirImmuno, sprintf('%s_crop_example.png', baseVivoFname));
    vivoCropBasePath = replace(vivoCropBasePath, '\', '\\');
    IJ.runMacro(sprintf('saveAs("PNG", "%s")', vivoCropBasePath));
    %     IJ.runMacro(sprintf('saveAs("Tiff", "%s")', vivoCropBasePath));
    IJ.run("Close");

    % adjust x, y and zoom until the two images overlay
    cropApp = immuno_cropper(immunoCropBasePath, vivoCropBasePath, guessImmuno(1:2), immunoInfo.resolutionXY);

    waitfor(cropApp,'selectionDone')
    if cropApp.selectionDone == 1

        cropBox = cropApp.outputCoords;
        IJ.runMacro(['selectWindow("' fnameImmuno '");']);
        % Then find coordinates and send them off for cropping
        IJ.runMacro(sprintf('makeRectangle(%d, %d, %d, %d)', cropBox(1), cropBox(2)-cropBox(4), cropBox(3), cropBox(4)));
        MIJ.run('Crop')

        close(cropApp.UIFigure)
    else
        warning('Cropping rejected')
    end

end

%% Save the transformed immuno stack
IJ.runMacro(['selectWindow("' fnameImmuno '");']);
fnamesave = fullfile(dirImmuno, sprintf('%s_Transformed_%s.tif', baseVivoFname, baseImmunoFname));
fnamesave = strrep(fnamesave,'\','/');
IJ.runMacro(['saveAs("Tiff", "' fnamesave '");']);

fnameImmuno = char(MIJ.getCurrentTitle);

%% Shear the transformed immuno stack
if options.shearImmunoStack
    fnamesave = fullfile(dirImmuno, sprintf('%s_Sheared_%s.tif', baseVivoFname, baseImmunoFname));
    shearedStack = shearImmunoStack(MIJ, IJ, fnameImmuno, fnamesave, 4);
end

% Suggest manual saving of the recorder until an automatic setup can be worked out.
uiwait(msgbox(sprintf('Saving a macro of all actions during the alignment is recommended. Please click "Create" and save in %s', dirImmuno)));

end
