
What Was Fixed
<ul>
  <li> Credentials in wget: Added --user and --password via a Bash array (wget_auth) so passwords with special characters don't break the URL or word-split. </li>
  <li> ftp Heredoc & Exit Code: Removed quotes around <<-EOTEXT and "2>&1", indented with actual tabs so <<- strips them properly, and captured RETVAL=${PIPESTATUS[0]} so tee doesn't mask an FTP failure. </li>
  <li> lynx Fallback: Implemented your commented-out lynx -source block with -auth=ID:PASSWD support and redirected output to "$file". </li>
  <li> Modern Builtins: Replaced type -path with POSIX-standard command -v. </li>
  </ul>
