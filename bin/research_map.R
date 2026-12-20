# Read unique OpenAlex work IDs cited by each DOI. No network access here.
suppressPackageStartupMessages(library(igraph))
refs <- jsonlite::fromJSON(file("stdin"), simplifyVector = FALSE)
refs <- lapply(refs, function(r) unique(unlist(r)))
refs <- refs[lengths(refs) > 0]
stopifnot(length(refs) > 1)

# Document-by-reference incidence product, equivalent to bibliometrix coupling.
ids <- unlist(refs, use.names = FALSE)
incidence <- Matrix::sparseMatrix(i = rep(seq_along(refs), lengths(refs)),
                                  j = match(ids, unique(ids)), x = 1)
counts <- as.matrix(Matrix::tcrossprod(incidence))
weights <- counts / sqrt(outer(diag(counts), diag(counts)))
diag(weights) <- 0
active <- which(rowSums(weights) > 0)
stopifnot(length(active) > 1)
g <- graph_from_adjacency_matrix(weights[active, active], mode = "undirected", weighted = TRUE)
opts <- list(graph = g, objective_function = "modularity", weights = E(g)$weight, n_iterations = 10)
# Ubuntu and local installations use different igraph argument names.
parameter <- if ("resolution" %in% names(formals(cluster_leiden))) "resolution" else "resolution_parameter"
opts[[parameter]] <- 1.4
runs <- vector("list", 100)
scores <- numeric(100)
for (i in seq_along(runs)) {
  set.seed(i)
  runs[[i]] <- as.integer(membership(do.call(cluster_leiden, opts)))
  scores[i] <- modularity(g, runs[[i]], weights = E(g)$weight, resolution = 1.4)
}
groups <- runs[[which.max(scores)]]
edges <- which(upper.tri(counts) & counts > 0, arr.ind = TRUE)
links <- cbind(edges - 1L, counts[edges])
cat(jsonlite::toJSON(list(dois = names(refs), active = active - 1L,
                          groups = groups, links = links), auto_unbox = FALSE))
