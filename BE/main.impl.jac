"""
Implementation of all agent methods for Codebase Genius
"""

import os;
import json;
import from utils { 
    validate_github_url, get_repo_name_from_url, clone_repository,
    cleanup_directory, ensure_directory, is_ignored_directory,
    is_code_file, is_documentation_file, read_file_safe
}

# -------------------------------------------
# Implementation of CodeGenius (Supervisor)
# -------------------------------------------

impl CodeGenius.start_documentation_job {
    # Start a new documentation job for the given repository
    # Update session with repo info
    session.repo_url = repo_url;
    session.repo_name = get_repo_name_from_url(repo_url);
    session.update_status("initiated", f"Starting documentation for {session.repo_name}");
    
    # Create output directory
    output_base = os.path.join(os.getcwd(), "outputs");
    ensure_directory(output_base);
    session.output_dir = os.path.join(output_base, session.repo_name);
    ensure_directory(session.output_dir);
    
    # Create DocumentationJob node and link to session
    doc_job = DocumentationJob(
        repo_url=repo_url,
        repo_name=session.repo_name,
        status="initiated"
    );
    session ++> doc_job;
    
    return f"Documentation job initiated for {session.repo_name}. Session ID: {jid(session)}";
}

sem CodeGenius.validate_and_plan = """
Validate the GitHub repository URL and create a plan for documentation.
Check if the URL is valid, accessible, and return a structured plan.
Return format: {"valid": true/false, "message": "...", "plan": ["step1", "step2", ...]}
""";

sem CodeGenius.route_and_run = """
As the supervisor agent, you coordinate the entire documentation workflow.
If the user provides a GitHub URL, validate it and start the documentation job.
Break down the task into stages: cloning, mapping, analyzing, documenting.
Always provide clear status updates and next steps.
""";

# -------------------------------------------
# Implementation of RepoMapper
# -------------------------------------------

impl RepoMapper.clone_repo {
    # Clone the repository to a temporary directory
    session.update_status("cloning", f"Cloning repository {session.repo_url}");
    session.update_progress("cloning", 10.0, "Starting clone operation");
    
    # Create temporary directory for the repository
    temp_dir = os.path.join(os.getcwd(), "temp_repos", session.repo_name);
    
    # Clean up if exists
    cleanup_directory(temp_dir);
    
    # Clone the repository
    result = clone_repository(session.repo_url, temp_dir);
    
    if result["success"] {
        session.update_progress("cloning", 100.0, "Repository cloned successfully");
        
        # Store repo path in DocumentationJob
        doc_job_list = [session --> (`?DocumentationJob)];
        if doc_job_list {
            doc_job_list[0].repo_path = temp_dir;
        }
        
        return f"Successfully cloned repository to {temp_dir}";
    } else {
        session.update_status("failed", f"Failed to clone: {result['message']}");
        return f"Error: {result['message']}";
    }
}

impl RepoMapper.generate_file_tree {
    # Generate a structured file tree of the repository
    file_tree = {
        "name": os.path.basename(repo_path),
        "type": "directory",
        "path": repo_path,
        "children": [],
        "stats": {
            "total_files": 0,
            "total_dirs": 0,
            "code_files": 0,
            "doc_files": 0
        }
    };
    
    def traverse_directory(dir_path: str, parent: dict) {
        # Recursively traverse directory and build tree
        try {
            entries = os.listdir(dir_path);
            entries.sort();
            
            for entry in entries {
                entry_path = os.path.join(dir_path, entry);
                
                # Skip ignored directories
                if os.path.isdir(entry_path) and is_ignored_directory(entry) {
                    continue;
                }
                
                if os.path.isdir(entry_path) {
                    # Directory
                    dir_node = {
                        "name": entry,
                        "type": "directory",
                        "path": entry_path,
                        "children": []
                    };
                    parent["children"].append(dir_node);
                    file_tree["stats"]["total_dirs"] = file_tree["stats"]["total_dirs"] + 1;
                    traverse_directory(entry_path, dir_node);
                } else {
                    # File
                    file_node = {
                        "name": entry,
                        "type": "file",
                        "path": entry_path,
                        "size": os.path.getsize(entry_path)
                    };
                    parent["children"].append(file_node);
                    file_tree["stats"]["total_files"] = file_tree["stats"]["total_files"] + 1;
                    
                    if is_code_file(entry) {
                        file_tree["stats"]["code_files"] = file_tree["stats"]["code_files"] + 1;
                    }
                    if is_documentation_file(entry) {
                        file_tree["stats"]["doc_files"] = file_tree["stats"]["doc_files"] + 1;
                    }
                }
            }
        } except Exception as e {
            print(f"Error traversing {dir_path}: {e}");
        }
    }
    
    traverse_directory(repo_path, file_tree);
    return json.dumps(file_tree);
}

sem RepoMapper.summarize_readme = """
Read and summarize the README file(s) found in the repository.
Create a concise overview of the project including:
- Project purpose and description
- Key features
- Technologies used
- Installation/setup instructions (brief)
Keep the summary under 300 words.
""";

sem RepoMapper.map_repository = """
Coordinate the repository mapping process:
1. Clone the repository
2. Generate the file tree structure
3. Find and summarize README files
Store results in the session's DocumentationJob.
Provide progress updates at each stage.
""";

# -------------------------------------------
# Implementation of CodeAnalyzer
# -------------------------------------------

impl CodeAnalyzer.parse_source_files {
    # Parse source code files to extract structure
    parsed_data = {
        "files": [],
        "entities": {
            "functions": [],
            "classes": [],
            "modules": []
        }
    };
    
    for file_path in file_list {
        if not is_code_file(file_path) {
            continue;
        }
        
        try {
            content = read_file_safe(file_path, max_size=500000);  # 500KB max
            
            if content.startswith("[") {
                # File too large or error
                continue;
            }
            
            file_info = {
                "path": file_path,
                "name": os.path.basename(file_path),
                "lines": len(content.split('\n')),
                "size": len(content)
            };
            
            # Basic parsing for Python files
            if file_path.endswith('.py') {
                # Extract functions and classes (simple regex-based)
                lines = content.split('\n');
                for (i, line) in enumerate(lines) {
                    stripped = line.strip();
                    
                    # Detect functions
                    if stripped.startswith('def ') {
                        func_name = stripped.split('(')[0].replace('def ', '').strip();
                        parsed_data["entities"]["functions"].append({
                            "name": func_name,
                            "file": file_path,
                            "line": i + 1,
                            "type": "function"
                        });
                    }
                    
                    # Detect classes
                    if stripped.startswith('class ') {
                        class_name = stripped.split('(')[0].split(':')[0].replace('class ', '').strip();
                        parsed_data["entities"]["classes"].append({
                            "name": class_name,
                            "file": file_path,
                            "line": i + 1,
                            "type": "class"
                        });
                    }
                }
            }
            
            # Similar parsing for .jac files
            if file_path.endswith('.jac') {
                lines = content.split('\n');
                for (i, line) in enumerate(lines) {
                    stripped = line.strip();
                    
                    # Detect nodes
                    if stripped.startswith('node ') {
                        node_name = stripped.split('{')[0].split('(')[0].replace('node ', '').strip();
                        parsed_data["entities"]["classes"].append({
                            "name": node_name,
                            "file": file_path,
                            "line": i + 1,
                            "type": "node"
                        });
                    }
                    
                    # Detect walkers
                    if stripped.startswith('walker ') {
                        walker_name = stripped.split('{')[0].split('(')[0].replace('walker ', '').strip();
                        parsed_data["entities"]["classes"].append({
                            "name": walker_name,
                            "file": file_path,
                            "line": i + 1,
                            "type": "walker"
                        });
                    }
                    
                    # Detect functions/abilities
                    if stripped.startswith('def ') or stripped.startswith('can ') {
                        func_name = stripped.split('(')[0].split('{')[0].replace('def ', '').replace('can ', '').strip();
                        parsed_data["entities"]["functions"].append({
                            "name": func_name,
                            "file": file_path,
                            "line": i + 1,
                            "type": "ability" if 'can ' in stripped else "function"
                        });
                    }
                }
            }
            
            parsed_data["files"].append(file_info);
            
        } except Exception as e {
            print(f"Error parsing {file_path}: {e}");
        }
    }
    
    return json.dumps(parsed_data);
}

sem CodeAnalyzer.build_code_context_graph = """
Build a Code Context Graph (CCG) from parsed data.
Identify relationships between entities:
- Function calls
- Class inheritance
- Module imports
- Composition relationships
Return a graph structure showing these connections.
""";

sem CodeAnalyzer.query_relationships = """
Query the Code Context Graph to answer questions about code relationships.
Examples:
- "Which functions call train_model?"
- "What classes inherit from BaseModel?"
- "Show me the call graph for main()"
""";

sem CodeAnalyzer.analyze_codebase = """
Perform deep code analysis:
1. Parse all code files to extract functions, classes, modules
2. Build the Code Context Graph showing relationships
3. Identify entry points and high-impact modules
Store results in the session's DocumentationJob.
""";

# -------------------------------------------
# Implementation of DocGenie
# -------------------------------------------

sem DocGenie.generate_project_overview = """
Create a comprehensive project overview section including:
- Project name and purpose
- Key features and capabilities
- Architecture overview
- Technology stack
- Getting started guide
Use the README summary and file tree structure as input.
""";

sem DocGenie.generate_api_reference = """
Generate detailed API reference documentation from the Code Context Graph.
For each function/class/module:
- Name and signature
- Purpose/description
- Parameters and return types
- Usage examples where appropriate
- Related entities
Organize hierarchically by module/file.
""";

impl DocGenie.generate_diagrams {
    # Generate Mermaid diagrams for code structure
    # Parse CCG from JSON string
    try {
        ccg_data = json.loads(ccg);
    } except Exception as e {
        print(f"Error parsing CCG JSON: {e}");
        ccg_data = {};
    }
    
    diagrams = [];
    
    # Generate a simple class/module diagram
    if "classes" in ccg_data and len(ccg_data["classes"]) > 0 {
        mermaid_diagram = "```mermaid\nclassDiagram\n";
        
        for cls in ccg_data["classes"][:20] {  # Limit to first 20 classes
            class_name = cls.get("name", "Unknown");
            mermaid_diagram = mermaid_diagram + f"    class {class_name}\n";
        }
        
        mermaid_diagram = mermaid_diagram + "```\n";
        diagrams.append({
            "type": "class_diagram",
            "content": mermaid_diagram
        });
    }
    
    # Generate a simple file structure diagram
    mermaid_tree = "```mermaid\ngraph TD\n";
    mermaid_tree = mermaid_tree + "    Root[Project Root]\n";
    mermaid_tree = mermaid_tree + "```\n";
    
    diagrams.append({
        "type": "structure_diagram",
        "content": mermaid_tree
    });
    
    return json.dumps(diagrams);
}

sem DocGenie.assemble_documentation = """
Assemble all components into a final, well-structured markdown document.
Structure:
1. Title and Overview
2. Table of Contents
3. Project Overview
4. Architecture Diagrams
5. Installation & Setup
6. Usage Guide
7. API Reference
8. File Structure
Ensure proper markdown formatting, clear headings, and good organization.
""";

impl DocGenie.save_documentation {
    # Save the generated documentation to a file
    try {
        # Ensure output path directory exists
        os.makedirs(os.path.dirname(output_path), exist_ok=True);
        
        # Write documentation to file
        with open(output_path, 'w', encoding='utf-8') as f {
            f.write(documentation);
        }
        
        return f"Documentation saved successfully to {output_path}";
    } except Exception as e {
        return f"Error saving documentation: {str(e)}";
    }
}

sem DocGenie.create_documentation = """
Orchestrate the complete documentation generation process:
1. Generate project overview from README and file tree
2. Generate API reference from Code Context Graph
3. Create diagrams illustrating code structure
4. Assemble everything into a cohesive markdown document
5. Save the documentation to the output directory
Provide progress updates at each stage.
""";

# -------------------------------------------
# Implementation of main walker
# -------------------------------------------

sem codebase_genius.route_to_node = """
Route the user's request to the appropriate agent:
- If asking to document a repository or providing a GitHub URL -> CodeGenius
- If specifically about repository structure or file tree -> RepoMapper
- If about code analysis or relationships -> CodeAnalyzer
- If about documentation format or output -> DocGenie
Default to CodeGenius for general queries.
""";
