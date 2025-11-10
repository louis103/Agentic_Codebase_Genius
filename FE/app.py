"""
Codebase Genius - Streamlit Frontend
AI-powered code documentation system
"""

import streamlit as st
import requests
import json
import time
from datetime import datetime

# --- PAGE CONFIG ---
st.set_page_config(
    page_title="Codebase Genius",
    page_icon="📚",
    layout="wide",
)

# --- CSS STYLING ---
st.markdown("""
    <style>
        /* Main container styling */
        .main > div {
            max-width: 1200px;
            padding-left: 50px;
            padding-right: 50px;
        }

        /* Progress bar styling */
        .stProgress > div > div > div > div {
            background-color: #4CAF50;
        }

        /* Status badges */
        .status-badge {
            display: inline-block;
            padding: 5px 15px;
            border-radius: 12px;
            font-weight: bold;
            font-size: 14px;
            margin: 5px 0;
        }
        
        .status-idle { background-color: #e0e0e0; color: #333; }
        .status-cloning { background-color: #2196F3; color: white; }
        .status-mapping { background-color: #FF9800; color: white; }
        .status-analyzing { background-color: #9C27B0; color: white; }
        .status-documenting { background-color: #3F51B5; color: white; }
        .status-completed { background-color: #4CAF50; color: white; }
        .status-failed { background-color: #f44336; color: white; }

        /* Card styling */
        .info-card {
            background-color: #f8f9fa;
            border-left: 4px solid #4CAF50;
            padding: 15px;
            border-radius: 5px;
            margin: 10px 0;
        }
        
        .error-card {
            background-color: #ffebee;
            border-left: 4px solid #f44336;
            padding: 15px;
            border-radius: 5px;
            margin: 10px 0;
        }

        /* Button styling */
        .stButton > button {
            width: 100%;
            border-radius: 5px;
            height: 3em;
            font-weight: bold;
        }
    </style>
""", unsafe_allow_html=True)

# --- CONSTANTS ---
BASE_URL = "http://localhost:8000"
CODEBASE_GENIUS_ENDPOINT = f"{BASE_URL}/walker/codebase_genius"
GET_JOB_STATUS_ENDPOINT = f"{BASE_URL}/walker/get_job_status"
GET_DOCUMENTATION_ENDPOINT = f"{BASE_URL}/walker/get_documentation"
GET_ALL_SESSIONS_ENDPOINT = f"{BASE_URL}/walker/get_all_sessions"

# --- SESSION STATE INIT ---
if 'session_id' not in st.session_state:
    st.session_state.session_id = ""
if 'job_status' not in st.session_state:
    st.session_state.job_status = {}
if 'documentation' not in st.session_state:
    st.session_state.documentation = ""
if 'auto_refresh' not in st.session_state:
    st.session_state.auto_refresh = False

# --- HELPER FUNCTIONS ---

def get_status_badge(status):
    """Generate HTML for status badge"""
    status_lower = status.lower()
    return f'<span class="status-badge status-{status_lower}">{status.upper()}</span>'

def start_documentation_job(repo_url):
    """Start a new documentation job"""
    try:
        payload = {
            "utterance": f"Generate documentation for {repo_url}",
            "session_id": ""
        }
        response = requests.post(CODEBASE_GENIUS_ENDPOINT, json=payload, timeout=30)
        
        if response.status_code == 200:
            data = response.json()
            reports = data.get("reports", [])
            if reports:
                st.session_state.session_id = reports[0].get("session_id", "")
                st.session_state.auto_refresh = True
                return True, reports[0].get("response", "Job started")
        return False, f"Error: {response.status_code}"
    except Exception as e:
        return False, f"Error: {str(e)}"

def get_job_status(session_id):
    """Get current job status"""
    try:
        payload = {"session_id": session_id}
        response = requests.post(GET_JOB_STATUS_ENDPOINT, json=payload, timeout=10)
        
        if response.status_code == 200:
            data = response.json()
            reports = data.get("reports", [])
            if reports:
                return reports[0]
        return {}
    except Exception as e:
        st.error(f"Error fetching status: {str(e)}")
        return {}

def get_documentation(session_id):
    """Retrieve generated documentation"""
    try:
        payload = {"session_id": session_id}
        response = requests.post(GET_DOCUMENTATION_ENDPOINT, json=payload, timeout=10)
        
        if response.status_code == 200:
            data = response.json()
            reports = data.get("reports", [])
            if reports:
                return reports[0]
        return {}
    except Exception as e:
        st.error(f"Error fetching documentation: {str(e)}")
        return {}

def get_all_sessions():
    """Get all documentation sessions"""
    try:
        response = requests.post(GET_ALL_SESSIONS_ENDPOINT, timeout=10)
        
        if response.status_code == 200:
            data = response.json()
            reports = data.get("reports", [])
            if reports and isinstance(reports[0], list):
                return reports[0]
        return []
    except Exception as e:
        st.error(f"Error fetching sessions: {str(e)}")
        return []

# --- TITLE ---
st.title("📚 Codebase Genius")
st.markdown("*AI-Powered Code Documentation System*")

# --- SIDEBAR ---
with st.sidebar:
    st.header("⚙️ Settings")
    
    st.subheader("Documentation Job")
    if st.session_state.session_id:
        st.info(f"**Session ID:**\n`{st.session_state.session_id[:20]}...`")
        
        if st.button("🔄 New Job"):
            st.session_state.session_id = ""
            st.session_state.job_status = {}
            st.session_state.documentation = ""
            st.session_state.auto_refresh = False
            st.rerun()
    else:
        st.warning("No active session")
    
    st.divider()
    
    # Auto-refresh toggle
    auto_refresh = st.checkbox("Auto-refresh status", value=st.session_state.auto_refresh)
    if auto_refresh != st.session_state.auto_refresh:
        st.session_state.auto_refresh = auto_refresh
    
    if st.session_state.auto_refresh and st.session_state.session_id:
        refresh_interval = st.slider("Refresh interval (seconds)", 5, 30, 10)
    
    st.divider()
    
    # About section
    st.subheader("ℹ️ About")
    st.markdown("""
    **Codebase Genius** automatically generates comprehensive documentation for any GitHub repository.
    
    **Features:**
    - 🗂️ Repository mapping
    - 🔍 Code analysis
    - 📊 Relationship graphs
    - 📝 Markdown docs
    """)

# --- MAIN TABS ---
tab1, tab2, tab3 = st.tabs(["🚀 Generate Docs", "📊 Job Status", "📜 Past Jobs"])

# ========================
# TAB 1: GENERATE DOCS
# ========================
with tab1:
    st.header("Generate Documentation")
    
    st.markdown("""
    Enter a GitHub repository URL to automatically generate comprehensive documentation.
    The system will:
    1. Clone the repository
    2. Map the file structure
    3. Analyze the code
    4. Generate markdown documentation
    """)
    
    # Input form
    with st.form("repo_form"):
        repo_url = st.text_input(
            "GitHub Repository URL",
            placeholder="https://github.com/username/repository",
            help="Enter a public GitHub repository URL"
        )
        
        col1, col2, col3 = st.columns([2, 1, 1])
        with col1:
            submitted = st.form_submit_button("🚀 Generate Documentation", use_container_width=True)
        with col2:
            st.markdown("")  # Spacing
        with col3:
            st.markdown("")  # Spacing
    
    if submitted and repo_url:
        if not repo_url.startswith("http"):
            st.error("❌ Please enter a valid URL starting with http:// or https://")
        elif "github.com" not in repo_url.lower():
            st.error("❌ Please enter a valid GitHub repository URL")
        else:
            with st.spinner("🔄 Starting documentation job..."):
                success, message = start_documentation_job(repo_url)
                
                if success:
                    st.success(f"✅ {message}")
                    st.info(f"**Session ID:** `{st.session_state.session_id}`")
                    st.markdown("Switch to the **Job Status** tab to monitor progress.")
                    time.sleep(2)
                    st.rerun()
                else:
                    st.error(f"❌ {message}")
    
    # Show example
    with st.expander("📖 Example URLs"):
        st.markdown("""
        Try these example repositories:
        - `https://github.com/psf/requests`
        - `https://github.com/pallets/flask`
        - `https://github.com/django/django`
        - `https://github.com/jaseci-labs/jaclang`
        """)

# ========================
# TAB 2: JOB STATUS
# ========================
with tab2:
    st.header("Job Status & Progress")
    
    if not st.session_state.session_id:
        st.info("ℹ️ No active job. Start a new documentation job in the **Generate Docs** tab.")
    else:
        # Manual refresh button
        col1, col2 = st.columns([3, 1])
        with col2:
            if st.button("🔄 Refresh Status", use_container_width=True):
                st.rerun()
        
        # Fetch current status
        with st.spinner("Fetching status..."):
            status_data = get_job_status(st.session_state.session_id)
            st.session_state.job_status = status_data
        
        if status_data:
            # Display status
            status = status_data.get("status", "unknown")
            repo_url = status_data.get("repo_url", "")
            repo_name = status_data.get("repo_name", "")
            progress = status_data.get("progress", {})
            history = status_data.get("history", [])
            
            # Status header
            st.markdown(f"### Repository: `{repo_name}`")
            if repo_url:
                st.markdown(f"**URL:** [{repo_url}]({repo_url})")
            
            st.markdown(get_status_badge(status), unsafe_allow_html=True)
            
            # Progress bars
            if progress:
                st.subheader("Progress")
                for stage, stage_data in progress.items():
                    percentage = stage_data.get("percentage", 0)
                    message = stage_data.get("message", "")
                    
                    st.markdown(f"**{stage.capitalize()}**")
                    st.progress(percentage / 100.0)
                    if message:
                        st.caption(message)
            
            # History log
            if history:
                with st.expander("📋 Activity Log", expanded=False):
                    for entry in reversed(history[-10:]):
                        st.text(entry)
            
            # Download button if completed
            if status == "completed":
                st.success("✅ Documentation generation completed!")
                
                if st.button("📥 Download Documentation", use_container_width=True):
                    doc_data = get_documentation(st.session_state.session_id)
                    if doc_data and "documentation" in doc_data:
                        st.session_state.documentation = doc_data["documentation"]
                        
                        # Provide download
                        st.download_button(
                            label="💾 Download Markdown File",
                            data=st.session_state.documentation,
                            file_name=f"{repo_name}_documentation.md",
                            mime="text/markdown",
                            use_container_width=True
                        )
            
            elif status == "failed":
                st.error("❌ Documentation generation failed. Check the activity log for details.")
        
        # Auto-refresh logic
        if st.session_state.auto_refresh and status not in ["completed", "failed"]:
            time.sleep(refresh_interval if 'refresh_interval' in locals() else 10)
            st.rerun()

# ========================
# TAB 3: PAST JOBS
# ========================
with tab3:
    st.header("Past Documentation Jobs")
    
    if st.button("🔄 Refresh List"):
        st.rerun()
    
    sessions = get_all_sessions()
    
    if not sessions:
        st.info("ℹ️ No past jobs found.")
    else:
        st.markdown(f"**Total Jobs:** {len(sessions)}")
        
        # Display sessions as cards
        for session in reversed(sessions):  # Most recent first
            session_id = session.get("id", "")
            created_at = session.get("created_at", "")
            repo_name = session.get("repo_name", "Unknown")
            repo_url = session.get("repo_url", "")
            status = session.get("status", "unknown")
            
            with st.container():
                col1, col2, col3 = st.columns([3, 2, 1])
                
                with col1:
                    st.markdown(f"**{repo_name}**")
                    if repo_url:
                        st.caption(repo_url)
                
                with col2:
                    st.markdown(get_status_badge(status), unsafe_allow_html=True)
                    st.caption(f"Created: {created_at[:19]}")
                
                with col3:
                    if st.button("View", key=session_id):
                        st.session_state.session_id = session_id
                        st.switch_page
                        st.rerun()
                
                st.divider()

# --- FOOTER ---
st.markdown("---")
st.markdown(
    "<div style='text-align: center; color: #666;'>"
    "Built with ❤️ using JacLang & Streamlit | Codebase Genius v1.0"
    "</div>",
    unsafe_allow_html=True
)
