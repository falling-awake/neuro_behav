import sys
import numpy as np
import tifffile
import cv2
from PyQt5.QtWidgets import QApplication, QMainWindow, QWidget, QLabel, QPushButton, QFileDialog, QInputDialog
from PyQt5.QtGui import QPixmap, QImage, QPainter, QPen
from PyQt5.QtCore import Qt, QPoint
import pyqtgraph as pg

class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()

        # create the main widget
        self.central_widget = QWidget()
        self.setCentralWidget(self.central_widget)

        # create the image display widget
        self.image_widget = pg.ImageView()
        self.image_widget.ui.menuBtn.hide()
        self.image_widget.ui.roiBtn.hide()
        self.image_widget.ui.normBtn.hide()
        self.image_widget.ui.histogram.hide()

        # create the "Load Image" button
        self.load_button = QPushButton('Load Image', self.central_widget)
        self.load_button.clicked.connect(self.load_image)

        # create the "Draw Oval" button
        self.draw_button = QPushButton('Draw Oval', self.central_widget)
        self.draw_button.clicked.connect(self.draw_oval)

        # create the "Save Mask" button
        self.save_button = QPushButton('Save Mask', self.central_widget)
        self.save_button.clicked.connect(self.save_mask)

        # set the layout of the main widget
        layout = pg.LayoutWidget()
        layout.addWidget(self.load_button, row=0, col=0)
        layout.addWidget(self.draw_button, row=0, col=1)
        layout.addWidget(self.save_button, row=0, col=2)
        layout.addWidget(self.image_widget, row=1, col=0, colspan=3)
        self.central_widget.setLayout(layout)

    def load_image(self):
        # open a file dialog to select an image file
        file_path, _ = QFileDialog.getOpenFileName(self, 'Open File', filter='*.tif')

        # load the image file
        self.image = tifffile.imread(file_path)

        # set the image display widget to show the loaded image
        self.image_widget.setImage(self.image, autoRange=False)

    def draw_oval(self):
        # create a new ROI item on the image display widget
        self.roi = pg.EllipseROI([50, 50], [100, 100], pen='r', movable=True)
        self.image_widget.addItem(self.roi)

    def save_mask(self):
        # create a binary mask where everything outside the oval is masked out
        mask = np.zeros_like(self.image, dtype=np.uint8)
        mask[self.roi.getArrayRegion(np.ones_like(self.image), self.image_widget.imageItem)] = 1

        # open a file dialog to select where to save the mask
        file_path, _ = QFileDialog.getSaveFileName(self, 'Save File', filter='*.npy')

        # save the mask as a numpy array
        np.save(file_path, mask)

if __name__ == '__main__':
    app = QApplication(sys.argv)
    main_window = MainWindow()
    main()
