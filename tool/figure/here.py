"""where this tool is, and a folder for what it works out on the way"""
import os,tempfile
HERE=os.path.dirname(os.path.abspath(__file__)); APP=os.path.normpath(HERE+'/../..'); TMP=os.environ.get('FIGURE_TMP') or os.path.join(tempfile.gettempdir(),'gymmane_figure')
os.makedirs(TMP,exist_ok=True)
