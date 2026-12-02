library(shiny)
library(visNetwork)

ui <- fluidPage(
  tagList(
    div(
      fileInput("nodes_file", "Load a saved nodes file"),
      fileInput("edges_file", "Load a saved edges file")
    ),
    div(
      downloadButton("save_file", "Save Network")
    ),
    div(
      visNetworkOutput("network")
    )
  )
)

server <- function(input, output) {

  nodes_blank = data.frame(
    id = character(),
    label = character()
  )
  edges_blank = data.frame(
    id = character(),
    from = character(),
    to = character()
  )
  
  net <- reactiveValues(
    nodes_base = nodes_blank,
    edges_base = edges_blank,
    nodes = nodes_blank,
    edges = edges_blank
  )

  observeEvent(input$nodes_file, {
    req(input$nodes_file$datapath)
    net$nodes_base <- read.delim(
      input$nodes_file$datapath,
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
    net$nodes <- net$nodes_base
  })

  observeEvent(input$edges_file, {
    req(input$edges_file$datapath)
    net$edges_base <- read.delim(
      input$edges_file$datapath,
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
    net$edges <- net$edges_base
  })

  output$network <- renderVisNetwork({
    visNetwork(net$nodes_base, net$edges_base) |> 
      visOptions(manipulation = list(enabled = TRUE)) |> 
      visNodes(physics = FALSE)
  })

  observeEvent(input$network_graphChange, {
    event <- input$network_graphChange
    nodes <- net$nodes
    edges <- net$edges

    if (event$cmd == "deleteElements") {
      deleted_nodes <- unlist(event$nodes, use.names = FALSE)
      deleted_edges <- unlist(event$edges, use.names = FALSE)
      net$nodes <- nodes[!nodes$id %in% deleted_nodes, , drop = FALSE]
      net$edges <- edges[!edges$id %in% deleted_edges, , drop = FALSE]
      return()
    }

    update_data <- function(data, command) {
      fields <- intersect(names(data), names(event))
      if (!length(fields)) return(data)

      values <- unlist(event[fields], use.names = TRUE)
      if (command %in% c("addNode", "addEdge")) {
        new_row <- as.data.frame(
          as.list(values),
          stringsAsFactors = FALSE,
          optional = TRUE
        )
        names(new_row) <- fields
        for (field in setdiff(names(data), fields)) new_row[[field]] <- NA
        return(rbind(data, new_row[names(data)]))
      }

      if (command %in% c("editNode", "editEdge")) {
        rows <- which(data$id == event$id)
        if (length(rows)) data[rows, fields] <- as.list(values)
      }
      data
    }

    if (event$cmd %in% c("addNode", "editNode")) {
      net$nodes <- update_data(nodes, event$cmd)
    } else if (event$cmd %in% c("addEdge", "editEdge")) {
      net$edges <- update_data(edges, event$cmd)
    }
  })

  output$save_file <- downloadHandler(
    filename = function() {
      paste0("network_", Sys.Date(), ".zip")
    },
    content = function(file) {
      tmpdir <- tempfile("network-")
      dir.create(tmpdir)
      on.exit(unlink(tmpdir, recursive = TRUE), add = TRUE)
      write.table(
        net$nodes, file.path(tmpdir, "nodes.tsv"),
        quote = FALSE, sep = "\t", row.names = FALSE
      )
      write.table(
        net$edges, file.path(tmpdir, "edges.tsv"),
        quote = FALSE, sep = "\t", row.names = FALSE
      )
      zip::zip(
        zipfile = file,
        files = c("nodes.tsv", "edges.tsv"),
        root = tmpdir,
        mode = "mirror"
      )
    }
  )

}

shinyApp(ui = ui, server = server)
