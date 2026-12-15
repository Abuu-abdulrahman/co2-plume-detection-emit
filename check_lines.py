from hapi import db_begin, getColumns
import numpy as np

db_begin('hitran_data')
nu, sw = getColumns('CO2', ['nu', 'sw'])
nu = np.asarray(nu)
sw = np.asarray(sw)
m = (nu >= 4650) & (nu <= 5150)
print('lines in range:', m.sum())
i = np.argmax(np.where(m, sw, 0))
print('strongest line: nu %.3f cm-1, S %.3e cm-1/(molecule cm-2)' % (nu[i], sw[i]))