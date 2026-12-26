clc;clear;close all;clearvars;  

dirInfo=dir('./p1/Map Set/');
fileNames={dirInfo.name};
imageNames=fileNames(3:end);


TRAIN=cell(2,numel(imageNames));
TRAIN(1,:)=cellfun(@(f) imread(['./p1/Map Set','\',f]),imageNames,'UniformOutput',false);
TRAIN(2,:)=cellfun(@(f) f(1),imageNames,'UniformOutput',false);

save('TRAININGSET.mat','TRAIN');
clear;
