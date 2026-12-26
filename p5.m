clc;
close all;
clear;

[icFile,icPath] = uigetfile({'*.jpg;*.bmp;*.png;*.tif','IC'});
IC_Image = fullfile(icPath, icFile);

[pcbFile,pcbPath] = uigetfile({'*.jpg;*.bmp;*.png;*.tif','PCB'});
PCB_Image = fullfile(pcbPath, pcbFile);

ICrecognition(IC_Image,PCB_Image);
