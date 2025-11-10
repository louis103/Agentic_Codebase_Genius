# 📚 Codebase Genius - Although incomplete as I encountered many errors

**AI-Powered Automated Code Documentation System**

Codebase Genius is a multi-agent system built with JacLang that automatically generates comprehensive documentation for any GitHub repository. It leverages AI to analyze code structure, understand relationships, and produce high-quality markdown documentation.

## 🌟 Features

- **🤖 Multi-Agent Architecture**: Coordinated agents handle different aspects of documentation
- **🗂️ Repository Mapping**: Automatically clones and maps repository structure
- **🔍 Code Analysis**: Deep code parsing to extract functions, classes, and relationships
- **📊 Code Context Graph (CCG)**: Visual representation of code relationships
- **📝 Markdown Generation**: Professional documentation with diagrams and API references
- **🎨 Beautiful UI**: Streamlit-based interface for easy interaction
- **📈 Real-time Progress**: Track documentation generation in real-time

## 🏗️ Architecture

Codebase Genius follows a multi-agent architecture with specialized agents:

### Agents

1. **CodeGenius (Supervisor)** 🎯
   - Orchestrates the entire workflow
   - Validates repository URLs
   - Manages documentation jobs
   - Coordinates other agents

2. **RepoMapper** 🗺️
   - Clones GitHub repositories
   - Generates file tree structure
   - Summarizes README files
   - Identifies entry points

3. **CodeAnalyzer** 🔬
   - Parses source code files
   - Extracts functions, classes, and modules
   - Builds Code Context Graph (CCG)
   - Analyzes code relationships

4. **DocGenie** ✍️
   - Generates project overview
   - Creates API reference documentation
   - Produces Mermaid diagrams
   - Assembles final markdown document

## 📁 Project Structure

```
codebaseGenius/
├── BE/                          # Backend (JacLang)
│   ├── agent_core.jac          # Core agent infrastructure
│   ├── main.jac                # Agent node definitions
│   ├── main.impl.jac           # Agent implementations
│   ├── utils.jac               # Utility functions
│   └── requirements.txt        # Backend dependencies
├── FE/                          # Frontend (Streamlit)
│   ├── app.py                  # Streamlit UI
│   └── requirements.txt        # Frontend dependencies
└── README.md                    # This file
```

## 🚀 Setup Instructions

### Prerequisites

- Python 3.10 or higher
- Git installed on your system
- Internet connection for cloning repositories
- API key for Gemini AI (or OpenAI)

### Backend Setup

1. **Navigate to the backend directory**
   ```bash
   cd codebaseGenius/BE
   ```

2. **Create and activate a virtual environment**
   ```bash
   python3 -m venv venv
   
   # On Windows
   venv\Scripts\activate
   
   # On Linux/Mac
   source venv/bin/activate
   ```

3. **Install dependencies**
   ```bash
   pip install -r requirements.txt
   ```

4. **Set up environment variables**
   
   Create a `.env` file in the `BE` directory:
   ```env
   GEMINI_API_KEY=your_gemini_api_key_here
   # Or use OpenAI
   # OPENAI_API_KEY=your_openai_api_key_here
   ```

5. **Start the Jac server**
   ```bash
   jac serve main.jac
   ```
   
   The server will start on `http://localhost:8000`

### Frontend Setup

1. **Open a new terminal and navigate to the frontend directory**
   ```bash
   cd codebaseGenius/FE
   ```

2. **Install frontend dependencies**
   ```bash
   pip install -r requirements.txt
   ```

3. **Run the Streamlit app**
   ```bash
   streamlit run app.py
   ```
   
   The UI will open in your browser at `http://localhost:8501`

## 📖 Usage Guide

### Generating Documentation

1. **Start Both Services**
   - Ensure the Jac backend is running (`jac serve main.jac`)
   - Ensure the Streamlit frontend is running (`streamlit run app.py`)

2. **Open the Web Interface**
   - Navigate to `http://localhost:8501` in your browser

3. **Enter Repository URL**
   - Go to the "🚀 Generate Docs" tab
   - Enter a public GitHub repository URL
   - Example: `https://github.com/pallets/flask`
   - Click "🚀 Generate Documentation"

4. **Monitor Progress**
   - Switch to the "📊 Job Status" tab
   - Watch real-time progress as the system:
     - Clones the repository
     - Maps the file structure
     - Analyzes the code
     - Generates documentation

5. **Download Documentation**
   - Once completed, click "📥 Download Documentation"
   - Save the generated markdown file
   - View past jobs in the "📜 Past Jobs" tab

### API Endpoints

The backend exposes several REST API endpoints:

#### Start Documentation Job
```http
POST /walker/codebase_genius
Content-Type: application/json

{
  "utterance": "Generate documentation for https://github.com/user/repo",
  "session_id": ""
}
```

#### Get Job Status
```http
POST /walker/get_job_status
Content-Type: application/json

{
  "session_id": "session_id_here"
}
```

#### Get Documentation
```http
POST /walker/get_documentation
Content-Type: application/json

{
  "session_id": "session_id_here"
}
```

#### Get All Sessions
```http
POST /walker/get_all_sessions
Content-Type: application/json

{}
```

## 🎯 Key Features in Detail

### Repository Mapping
- Clones repository to temporary directory
- Builds hierarchical file tree
- Ignores common directories (.git, node_modules, etc.)
- Identifies code files and documentation files
- Extracts and summarizes README

### Code Analysis
- **Python Support**: Extracts functions, classes, methods
- **Jac Support**: Extracts nodes, walkers, abilities
- **Relationship Detection**: Identifies function calls, inheritance
- **Code Context Graph**: Visual representation of code structure

### Documentation Generation
- **Project Overview**: Description, features, tech stack
- **Installation Guide**: Setup instructions
- **API Reference**: Detailed function/class documentation
- **Diagrams**: Mermaid diagrams for visualization
- **File Structure**: Complete repository layout

## 🔧 Configuration

### Changing LLM Model

Edit `BE/main.jac` to change the AI model:

```python
# Use Gemini
glob llm = Model(model_name="gemini/gemini-2.0-flash-exp", verbose=False);

# Or use OpenAI
glob llm = Model(model_name="openai/gpt-4", verbose=False);
```

### Adjusting File Size Limits

Edit `BE/utils.jac` to change maximum file size for parsing:

```python
def read_file_safe(file_path: str, max_size: int = 1048576) -> str {
    # Change max_size value (in bytes)
    # Default: 1MB = 1048576 bytes
}
```

## 🐛 Troubleshooting

### Backend Issues

**Error: "Module not found"**
- Ensure you're in the correct directory
- Verify virtual environment is activated
- Reinstall dependencies: `pip install -r requirements.txt`

**Error: "Port already in use"**
- Kill existing process on port 8000
- Or change port: `jac serve main.jac --port 8001`

### Frontend Issues

**Error: "Connection refused"**
- Ensure backend is running on port 8000
- Check `BASE_URL` in `FE/app.py`

**UI not loading**
- Clear browser cache
- Try a different browser
- Check terminal for Streamlit errors

### Repository Cloning Issues

**Error: "Repository not found"**
- Verify the URL is correct and public
- Check internet connection
- Ensure Git is installed: `git --version`

**Error: "Permission denied"**
- Repository may be private
- Currently supports public repos only

## 📊 Sample Output

The generated documentation includes:

1. **Project Overview**
   - Purpose and description
   - Key features
   - Technology stack

2. **Installation Instructions**
   - Prerequisites
   - Setup steps
   - Configuration

3. **Architecture Diagrams**
   - Class diagrams
   - Component relationships
   - File structure

4. **API Reference**
   - Functions with signatures
   - Classes with methods
   - Modules with exports

5. **Usage Examples**
   - Code snippets
   - Common workflows
   - Best practices

## 🎓 Learning Resources

### JacLang Resources
- [Beginner's Guide to Jac](https://www.jac-lang.org/learn/beginners_guide_to_jac/)
- [Nodes and Edges](https://www.jac-lang.org/learn/data_spatial/nodes_and_edges/)
- [Walkers](https://www.jac-lang.org/learn/data_spatial/walkers/)
- [byLLM Integration](https://www.jac-lang.org/learn/jac-byllm/with_llm/)

## 🚧 Future Enhancements

- [ ] Support for more programming languages (Java, C++, Rust)
- [ ] Enhanced diagram generation (sequence diagrams, flowcharts)
- [ ] Private repository support via OAuth
- [ ] Customizable documentation templates
- [ ] Export to PDF/HTML formats
- [ ] Integration with CI/CD pipelines
- [ ] Code quality metrics and analysis
- [ ] Incremental documentation updates

## 🤝 Contributing

Contributions are welcome! Areas for improvement:

1. Add support for more programming languages
2. Enhance code parsing accuracy
3. Improve diagram generation
4. Add more documentation templates
5. Optimize performance for large repositories

## 📝 License

This project is part of an academic assignment and is provided as-is for educational purposes.

## 👥 Credits

**Built with:**
- [JacLang](https://www.jac-lang.org/) - Modern programming language with data spatial programming
- [byLLM](https://github.com/Jaseci-Labs/byllm) - Multi-tool prompting framework
- [Streamlit](https://streamlit.io/) - Web app framework
- [Gemini AI](https://deepmind.google/technologies/gemini/) - Large language model

**Inspired by:**
- Jaseci Labs Task Manager Example
- Agentic AI principles
- Modern documentation tools

## 📞 Support

For issues or questions:
1. Check the troubleshooting section
2. Review the JacLang documentation
3. Examine the reference Task Manager implementation
4. Check terminal logs for error messages
