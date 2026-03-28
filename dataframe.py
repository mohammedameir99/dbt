import pandas as pd

# Create a dataframe with 3 rows and 3 columns
data = {
    'Column1': [1, 2, 3],
    'Column2': [4, 5, 6],
    'Column3': [7, 8, 9]
}

df = pd.DataFrame(data)
print(df)
