"""
Codebase Genius - Main Agent Definitions
Multi-agent system for automated code documentation
"""

import from byllm.llm { Model }
import os;
include agent_core;
import from utils { 
    get_current_datetime, validate_github_url, get_repo_name_from_url,
    clone_repository, cleanup_directory, ensure_directory
}

# Initialize LLM model
glob llm = Model(model_name="gemini/gemini-2.5-flash", verbose=False);

# Routing nodes enum (extended)
enum RoutingNodes {
    CODE_GENIUS = "CodeGenius",
    REPO_MAPPER = "RepoMapper",
    CODE_ANALYZER = "CodeAnalyzer",
    DOC_GENIE = "DocGenie"
}

# File tree node to represent repository structure
node FileNode {
    has name: str = "";
    has path: str = "";
    has type: str = "";  # file or directory
    has size: int = 0;
    has extension: str = "";
}

# Code entity node to represent functions, classes, modules
node CodeEntity {
    has name: str = "";
    has type: str = "";  # function, class, module, node, walker
    has file_path: str = "";
    has line_start: int = 0;
    has line_end: int = 0;
    has docstring: str = "";
    has parameters: list[str] = [];
    has return_type: str = "";
}

# Code Genius - Supervisor Agent
# Orchestrates the entire documentation workflow
node CodeGenius(AgentBase) {
    def validate_and_plan(repo_url: str) -> str by llm();
    def start_documentation_job(repo_url: str, session: Session) -> str;
    def route_and_run(utterance: str, history: str, session: Session) -> str by llm(
        method="ReAct",
        tools=([self.validate_and_plan, self.start_documentation_job])
    );
}

# Repo Mapper Agent
# Handles repository cloning, file tree generation, and README summarization
node RepoMapper(AgentBase) {
    def clone_repo(repo_url: str, session: Session) -> str;
    def generate_file_tree(repo_path: str) -> str;
    def summarize_readme(repo_path: str) -> str by llm();
    def map_repository(repo_url: str, session: Session) -> str by llm(
        method="ReAct",
        tools=([self.clone_repo, self.generate_file_tree, self.summarize_readme])
    );
    def route_and_run(utterance: str, history: str, session: Session) -> str by llm(
        method="ReAct",
        tools=([self.map_repository])
    );
}

# Code Analyzer Agent
# Performs deep code analysis and builds Code Context Graph (CCG)
node CodeAnalyzer(AgentBase) {
    def parse_source_files(repo_path: str, file_list: list[str]) -> str;
    def build_code_context_graph(parsed_data: str) -> str by llm();
    def query_relationships(entity_name: str, ccg: str) -> str by llm();
    def analyze_codebase(repo_path: str, session: Session) -> str by llm(
        method="ReAct",
        tools=([self.parse_source_files, self.build_code_context_graph])
    );
    def route_and_run(utterance: str, history: str, session: Session) -> str by llm(
        method="ReAct",
        tools=([self.analyze_codebase, self.query_relationships])
    );
}

# DocGenie Agent
# Synthesizes final documentation from analysis results
node DocGenie(AgentBase) {
    def generate_project_overview(readme_summary: str, file_tree: str) -> str by llm();
    def generate_api_reference(ccg: str) -> str by llm();
    def generate_diagrams(ccg: str) -> str;
    def assemble_documentation(
        overview: str, 
        api_ref: str, 
        diagrams: str, 
        file_tree: str
    ) -> str by llm();
    def save_documentation(documentation: str, output_path: str) -> str;
    def create_documentation(session: Session) -> str by llm(
        method="ReAct",
        tools=([
            self.generate_project_overview,
            self.generate_api_reference,
            self.generate_diagrams,
            self.assemble_documentation,
            self.save_documentation
        ])
    );
    def route_and_run(utterance: str, history: str, session: Session) -> str by llm(
        method="ReAct",
        tools=([self.create_documentation])
    );
}

# Main walker for codebase genius
walker codebase_genius(agent) {
    def route_to_node(utterance: str, history: str) -> RoutingNodes by llm();
}

# Walker to get documentation result
walker get_documentation {
    has session_id: str = "";
    
    obj __specs__ {
        static has auth: bool = False;
    }
    
    can get_doc with `root entry {
        if not self.session_id {
            report {"error": "Session ID required"};
            disengage;
        }
        
        session = &(self.session_id);
        
        # Find associated DocumentationJob
        doc_job_list = [session --> (`?DocumentationJob)];
        if not doc_job_list {
            report {
                "error": "No documentation job found for this session",
                "status": session.status
            };
            disengage;
        }
        
        doc_job = doc_job_list[0];
        report {
            "session_id": self.session_id,
            "repo_name": doc_job.repo_name,
            "status": doc_job.status,
            "documentation": doc_job.documentation,
            "file_tree": doc_job.file_tree,
            "readme_summary": doc_job.readme_summary
        };
    }
}
