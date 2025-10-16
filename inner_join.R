# The BiocManager amd pacman packages are R package management tools. 
# They make it more straightforward to install certain packages
if (!require("BiocManager", quietly = TRUE))
  install.packages("BiocManager")
if(!require("pacman"))
  install.packages("pacman")

# Use the p_load function from the pacman package to check if packages are installed. 
# If not they are not installed, the function will download and and install them for you
pacman::p_load("tidyverse", "reshape2", "openxlsx", "data.table")

# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# Utility functions

#' Convert a dataframe to a matrix. First column becomes row names
#' @param mydataframe input dataframe
df2m <- function(mydataframe){
  mymatrix <- mydataframe
  rownames(mymatrix) <- mydataframe[,1]
  mymatrix[,1] <- NULL
  mymatrix <- as.matrix(mymatrix)
  mymatrix
}

#' Convert a matrix to a dataframe. Rows become first column.
#' @param column_name Name of the new column (defaults to "Row_variable")
m2df <- function(mymatrix, column_name = "Row_variable"){
  mydf <- as.data.frame(mymatrix)
  cur_names <- names(mydf)
  mydf[, column_name] <- rownames(mydf)
  rownames(mydf) <- NULL
  mydf <- mydf[,c(column_name,cur_names)]
  return(mydf)
}

# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
# -------------------------------------------------------------------------------------------------------------------------------------
THREADS = 2
options <- commandArgs(trailingOnly = TRUE)

input_dir <- options[1]
output_filename <- options[2]
file_pattern <- options[3]

if (is.na(file_pattern)){
	file_pattern <- ""
}


input_files.v <- list.files(input_dir,pattern = file_pattern,full.names = T)
print(length(input_files.v))

output.df <- data.table::fread(file = input_files.v[1], header = T, nThread = THREADS, sep = "\t")
for (filename in input_files.v[2:length(input_files.v)]){
	print(filename)
	data.df <- data.table::fread(file = filename, header = T, nThread = THREADS, sep = "\t")

	output.df <- dplyr::full_join(output.df,data.df)
}
print(head(output.df))
output.df <- output.df %>% replace(is.na(.), 0)
#output.df <- output.df %>% dplyr::mutate(dplyr::across(-1, ~dplyr::case_when(is.na(.) ~ 0, T ~ .)))

write.table(x = output.df, 
  file = output_filename, 
  sep = "\t", quote = F, row.names = F)




