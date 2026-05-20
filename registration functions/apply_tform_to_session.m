function f=apply_tform_to_session(session_dir)

w_dir= strrep(session_dir,'raw','reg');
if ~exist(w_dir)
    mkdir(w_dir)
end

tform_file =fullfile(session_dir,'tform_list.mat'); 
if exist(tform_file)
    load(tform_file);
else
    error('no transformation list file');
end


D=dir(session_dir);
D([D.isdir])=[];
for i=1:numel(D)
    i
    
    if (contains(D(i).name,'.tif','IgnoreCase',true))
        tform=tform_list(i);
        fname = fullfile(session_dir,D(i).name);
        reg_stack = apply_tform_to_stack(fname,tform);

        tokens=split(D(i).name,'.');
        w_name = fullfile(w_dir, [tokens{1},'.mat']);
        save(w_name,'reg_stack')
    end
end