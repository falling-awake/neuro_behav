from cProfile import label
from operator import ge
import os
from os.path import exists
import cProfile
import re
import sys
import csv
from time import time
from turtle import color
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.animation as animation
import matplotlib
import tkinter
from tkinter import filedialog
from pathlib import Path
from collections import deque
import pandas as pd
import seaborn as sns
from time import time
from itertools import groupby
from pyparsing import line, line_end
import scipy
from scipy.stats import norm
from pyparsing import line, line_end
from pickle import TRUE
from tkinter import filedialog
from pathlib import Path
import skimage
from skimage import io
import math
from functions import *
from plotting_functions import *
from tifffile import imwrite
import tifffile
from pystackreg import StackReg
import cv2

bkrunch2 = 'E:/data/'
session1_location = bkrunch2 + '1photon/raw/230202_MG014__no_cam_MG/run00_173751_06_allStim_visual'
session2_location = bkrunch2 + '1photon/raw/230209_MG014__no_cam_MG/run00_145807_07_reward_tactile'

start_time = time()
os.chdir(session1_location)
files = [f for f in os.listdir(session1_location) if os.path.isfile(os.path.join(session1_location, f))]
tiffs = [f for f in files if 'tif' in f]

session1_average = np.empty(shape = (len(tiffs), 512, 512))

for i in range(len(tiffs)):
    image = io.imread(tiffs[i])
    session1_average[i, :, :] = np.mean(image, axis = 0)

session1_average = np.mean(session1_average, axis = 0)
print('Obtaining session average image took {} m'.format(np.round((time()-start_time)/60, 2)))

start_time = time()
os.chdir(session2_location)
files2 = [f for f in os.listdir(session2_location) if os.path.isfile(os.path.join(session2_location, f))]
tiffs2 = [f for f in files2 if 'tif' in f]

session2_average = np.empty(shape = (len(tiffs2), 512, 512))

for i in range(len(tiffs2)):
    image = io.imread(tiffs2[i])
    session2_average[i, :, :] = np.mean(image, axis = 0)

session2_average = np.mean(session2_average, axis = 0)
print('Obtaining session average image took {} m'.format(np.round((time()-start_time)/60, 2)))

start_time = time()
sr = StackReg(StackReg.AFFINE)
tmat  = sr.register(session1_average, session2_average)
transformed = sr.transform(session2_average)
print('Registration (affine) took {} m'.format(np.round((time()-start_time)/60, 2)))

dat = list()
data = {'reference': session1_average, 'to_register': session2_average, 'transformed': transformed, 'tmat': tmat}
dat.append(data)
dat = np.array(dat)
desktop_save = 'C:\\Users\\mihaela\\Desktop\\transformation.npy'
np.save(desktop_save, dat)
print('hope it works')