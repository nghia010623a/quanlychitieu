package quanlychitieu.dto;

import lombok.Builder;
import lombok.Getter;

import java.util.List;

@Getter
@Builder
public class GroupMemberListResponse {
    private String myRole;
    private List<GroupMemberDto> members;
    private List<GroupMemberDto> pendingInvites;
}
