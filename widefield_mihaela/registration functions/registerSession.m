function [tform_list]= registerSession(referenceI, session_dir,plotIt,saveTlist)
D=dir(session_dir);
D([D.isdir])=[];
ind=0;
for i=1:numel(D)
    i
     if (contains(D(i).name,'.tif','IgnoreCase',true))
         ind=ind+1;
        im_stack=core.read_tif_3d(fullfile(session_dir,D(i).name));
        avg = nanmean(im_stack,3);

        tform=register2images(referenceI,avg,plotIt);

        tform_list(ind)=tform;
     end
end

if saveTlist
    % save list of tformation parameters (for each tif file in a session directory) to a mat file
    fname=fullfile(session_dir, 'tform_list.mat');
    save(fname,'tform_list');
end

%%


