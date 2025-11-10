"""
Utility functions for Codebase Genius
Provides helper functions for datetime, file operations, and repository management
"""

import from datetime { datetime }
import os;
import shutil;
import subprocess;

def get_current_datetime() -> str {
    return str(datetime.now());
}

def validate_github_url(url: str) -> bool {
    if not url {
        return False;
    }
    return "github.com" in url.lower();
}

def get_repo_name_from_url(url: str) -> str {
    # Example: https://github.com/user/repo.git -> repo
    # Example: https://github.com/user/repo -> repo
    parts = url.rstrip('/').rstrip('.git').split('/');
    if len(parts) >= 2 {
        return parts[-1];
    }
    return "unknown_repo";
}

# Clone a GitHub repository (returns dict for internal use, not exposed to LLM)
def clone_repository(repo_url: str, target_dir: str) -> dict {
    try {
        # Create target directory if it doesn't exist
        os.makedirs(target_dir, exist_ok=True);
        
        # Clone the repository
        result = subprocess.run(
            ["git", "clone", repo_url, target_dir],
            capture_output=True,
            text=True,
            timeout=300  # 5 minutes timeout
        );
        
        if result.returncode == 0 {
            return {
                "success": True,
                "message": f"Successfully cloned repository to {target_dir}"
            };
        } else {
            return {
                "success": False,
                "message": f"Failed to clone repository: {result.stderr}"
            };
        }
    } except subprocess.TimeoutExpired {
        return {
            "success": False,
            "message": "Repository cloning timed out (>5 minutes)"
        };
    } except Exception as e {
        return {
            "success": False,
            "message": f"Error cloning repository: {str(e)}"
        };
    }
}

def cleanup_directory(dir_path: str) -> bool {
    try {
        if os.path.exists(dir_path) {
            shutil.rmtree(dir_path);
            return True;
        }
        return True;
    } except Exception as e {
        print(f"Error cleaning up directory {dir_path}: {e}");
        return False;
    }
}

def ensure_directory(dir_path: str) -> bool {
    try {
        os.makedirs(dir_path, exist_ok=True);
        return True;
    } except Exception as e {
        print(f"Error creating directory {dir_path}: {e}");
        return False;
    }
}

def is_ignored_directory(dir_name: str) -> bool {
    ignored_dirs = [
        ".git", ".gitignore", "node_modules", "__pycache__", ".venv", "venv",
        ".env", "env", "dist", "build", ".pytest_cache", ".mypy_cache",
        ".tox", "htmlcov", ".coverage", ".idea", ".vscode", ".DS_Store",
        "eggs", ".eggs", "*.egg-info", ".cache"
    ];
    return dir_name in ignored_dirs or dir_name.startswith('.');
}

def is_code_file(filename: str) -> bool {
    code_extensions = [
        ".py", ".jac", ".js", ".ts", ".jsx", ".tsx", ".java", ".c", ".cpp",
        ".h", ".hpp", ".cs", ".go", ".rs", ".rb", ".php", ".swift", ".kt",
        ".scala", ".r", ".m", ".sh", ".bash", ".sql"
    ];
    return any(filename.endswith(ext) for ext in code_extensions);
}

def is_documentation_file(filename: str) -> bool {
    doc_files = ["readme.md", "readme.rst", "readme.txt", "readme", "contributing.md"];
    return filename.lower() in doc_files;
}

def read_file_safe(file_path: str, max_size: int = 1048576) -> str {
    try {
        if os.path.getsize(file_path) > max_size {
            return f"[File too large: {os.path.getsize(file_path)} bytes]";
        }
        with open(file_path, 'r', encoding='utf-8', errors='ignore') as f {
            return f.read();
        }
    } except Exception as e {
        return f"[Error reading file: {str(e)}]";
    }
}
