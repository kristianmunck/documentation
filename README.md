# LikeC4 Architecture Diagrams

This repository contains architecture diagrams defined using [LikeC4](https://likec4.dev/), a modeling language for describing software architecture and generating diagrams from code.

## Quick Start

### Using Docker Compose (Recommended)

Start the LikeC4 server to view and edit diagrams:

```bash
docker-compose up --build
```

Then open your browser to:
- **Diagrams**: http://localhost:5173
- **HMR (Hot Module Reload)**: http://localhost:24678

The server will automatically reload when you make changes to `.c4` files in the `data/` directory.

### Using Docker

Build the image:
```bash
docker build -t likec4-compiler .
```

**Serve diagrams:**
```bash
docker run --rm -p 5173:5173 -p 24678:24678 likec4-compiler likec4 serve --listen 0.0.0.0 .
```

**Build static site:**
```bash
docker run --rm -v $(pwd)/dist:/workspace/dist likec4-compiler
```

**Export diagrams:**
```bash
# Export as PNG
docker run --rm -v $(pwd)/output:/workspace/output likec4-compiler likec4 export png -o output .

# Export as JSON
docker run --rm -v $(pwd)/output:/workspace/output likec4-compiler likec4 export json -o output/model.json .
```

## Project Structure

```
.
├── data/                    # LikeC4 source files
│   ├── overview/           # Overview views
│   ├── shared/             # Shared specifications and components
│   ├── systems/            # System-specific diagrams
│   └── local_icons/        # Custom icons
├── Dockerfile              # Container configuration
├── docker-compose.yml      # Docker Compose setup
└── README.md              # This file
```

## Editing Diagrams

LikeC4 files use the `.c4` extension and follow the LikeC4 DSL syntax.

### Example

```c4
specification {
  element system
  element component
}

model {
  system mySystem {
    component frontend
    component backend

    frontend -> backend 'API calls'
  }
}

views {
  view index {
    include *
  }
}
```

For more information, see the [LikeC4 documentation](https://likec4.dev/).

## Configuration

The Docker setup uses:
- **LikeC4 Version**: `1.42.0` (configurable in `docker-compose.yml`)
- **Node.js**: `22-bookworm-slim`
- **Graphviz**: For diagram layouts
- **Non-root user**: Runs as `svcuser` for security

## Development

When running in serve mode, the server watches for file changes and automatically reloads diagrams. Make sure both ports 5173 and 24678 are accessible for HMR to work properly.

## License

See the [LikeC4 project](https://github.com/likec4/likec4) for licensing information.
