"""
Core agent infrastructure for Codebase Genius
Defines Memory, Session, and AgentBase classes
"""

import from dotenv { load_dotenv }
import sys;
import from utils { get_current_datetime }

# Memory node to store all sessions and documentation jobs
node Memory {}

# Session node to track user interactions and documentation jobs
node Session {
    has history: list[str] = [];
    has created_at: str = get_current_datetime();
    has repo_url: str = "";
    has repo_name: str = "";
    has status: str = "idle";  # idle, cloning, mapping, analyzing, documenting, completed, failed
    has progress: dict = {};
    has output_dir: str = "";
    
    def add_history(entry: str) {
        self.history = self.history + [entry];
    }
    
    def get_history -> str {
        return "\n".join(self.history[-10:]);
    }
    
    def update_status(new_status: str, message: str = "") {
        self.status = new_status;
        if message {
            self.add_history(f"[{new_status}] {message}");
        }
    }
    
    def update_progress(stage: str, percentage: float, message: str = "") {
        self.progress[stage] = {
            "percentage": percentage,
            "message": message,
            "timestamp": get_current_datetime()
        };
    }
}

# Documentation job node to store repository analysis results
node DocumentationJob {
    has repo_url: str = "";
    has repo_name: str = "";
    has repo_path: str = "";
    has file_tree: dict = {};
    has readme_summary: str = "";
    has code_context_graph: dict = {};
    has documentation: str = "";
    has created_at: str = get_current_datetime();
    has completed_at: str = "";
    has status: str = "pending";  # pending, processing, completed, failed
}

# Base class for all agents (similar to Toolbox in Task Manager)
node AgentBase {
    def route_and_run(utterance: str, history: str, session: Session) -> str abs;
    
    can execute with agent entry {
        session = visitor.session;
        response = self.route_and_run(visitor.utterance, session.get_history(), session);
        session.add_history(
            "user: " + visitor.utterance + "\nai: " + response
        );
        report {
            "session_id": jid(visitor.session),
            "response": response,
            "status": session.status,
            "progress": session.progress
        };
    }
}

# Routing nodes enum
enum RoutingNodes {
    REPO_MAPPER = "RepoMapper",
    CODE_ANALYZER = "CodeAnalyzer",
    DOC_GENIE = "DocGenie",
    CODE_GENIUS = "CodeGenius"
}

# Main agent walker (similar to task_manager walker)
walker agent {
    has utterance: str = "";
    has session_id: str = "";
    
    obj __specs__ {
        static has auth: bool = False;
    }
    
    def get_node_class(class_name: str) {
        main_mod = sys.modules.get("main");
        if main_mod and hasattr(main_mod, class_name) {
            return getattr(main_mod, class_name, None);
        }
        
        for (mod_name, mod) in sys.modules.items() {
            if mod and hasattr(mod, class_name) {
                return getattr(mod, class_name);
            }
        }
        return None;
    }
    
    def route_to_node(utterance: str, history: str) -> RoutingNodes abs;
    
    can execute with `root entry {
        # Get or create memory node
        memory_list = [root --> (`?Memory)];
        if not memory_list {
            memory_list = root ++> Memory();
        }
        memory = memory_list[0];
        
        # Get or create session
        if not self.session_id {
            session_list = memory ++> Session();
            self.session = session_list[0];
        } else {
            self.session = &(self.session_id);
        }
        
        # Route to appropriate agent node
        routed_node = self.route_to_node(self.utterance, self.session.get_history());
        node_cls = self.get_node_class(routed_node.value);
        
        if not node_cls {
            print(f"Failed to get node class: {routed_node.value}");
            return;
        }
        
        # Visit or create the routed node
        node_inst = node_cls();
        visit [-->(`?node_cls)] else {
            attached_routed_node = here ++> node_inst;
            visit attached_routed_node;
        }
    }
}

# Walker to get all sessions
walker get_all_sessions {
    obj __specs__ {
        static has auth: bool = False;
    }
    
    can get_all_sessions with `root entry {
        memory_list = [here --> (`?Memory)];
        if not memory_list {
            report "No sessions found.";
            disengage;
        }
        memory = memory_list[0];
        session_list = [memory --> (`?Session)];
        report [{
            "id": jid(session),
            "created_at": session.created_at,
            "repo_url": session.repo_url,
            "repo_name": session.repo_name,
            "status": session.status
        } for session in session_list];
    }
}

# Walker to get documentation job status
walker get_job_status {
    has session_id: str = "";
    
    obj __specs__ {
        static has auth: bool = False;
    }
    
    can get_status with `root entry {
        if not self.session_id {
            report {"error": "Session ID required"};
            disengage;
        }
        
        session = &(self.session_id);
        report {
            "session_id": self.session_id,
            "status": session.status,
            "progress": session.progress,
            "repo_url": session.repo_url,
            "repo_name": session.repo_name,
            "history": session.history
        };
    }
}

with entry {
    load_dotenv();
}
